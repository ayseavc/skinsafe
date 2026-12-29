import 'package:flutter_test/flutter_test.dart';
import 'package:skinsafe/data/seed/ingredients_seed.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/domain/services/inci_parser.dart';
import 'package:skinsafe/domain/services/skin_analysis_engine.dart';

void main() {
  const parser = InciParser();
  const engine = SkinAnalysisEngine();

  Product externalProduct(String rawLabel) => Product(
    barcode: '9990001112223',
    name: 'Bağımsız Etiket Test Ürünü',
    brand: 'ExternalLab',
    category: 'Serum',
    rawIngredientsText: rawLabel,
    ingredientNames: const [],
    source: ProductSource.manual,
  );

  group('Independent engine validation (outside seed catalog)', () {
    test(
      'reports real unknown ingredients cleanly and notes them in summary',
      () {
        const label =
            'Aqua (Water), Glycerin, Xylitylglucoside, Anhydroxylitol, '
            'Acrylates/C10-30 Alkyl Acrylate Crosspolymer, Tetrasodium EDTA, '
            'Ethylhexylglycerin';

        final result = engine.analyze(
          product: externalProduct(label),
          profile: UserSkinProfile.defaultProfile,
          dictionary: kSeedIngredients,
        );

        expect(
          result.safeIngredients.map((e) => e.id),
          containsAll(['aqua', 'glycerin']),
        );
        expect(
          result.unknownIngredients,
          containsAll([
            'Xylitylglucoside',
            'Anhydroxylitol',
            'Acrylates/C10-30 Alkyl Acrylate Crosspolymer',
            'Tetrasodium EDTA',
            'Ethylhexylglycerin',
          ]),
        );
        expect(result.compatibilityScore, inInclusiveRange(0, 100));
        expect(
          result.summaryRecommendationTr,
          contains('5 içerik henüz sözlükte'),
        );
      },
    );

    test('handles noisy percentages, brackets, semicolons, newlines, +/- and CI codes', () {
      const noisyLabel = '''
Ingredients / İçindekiler:
Aqua 60%; Niacinamide [Vitamin B3] 5%;
- 1,2-Hexanediol;
May Contain: [+/- CI 77891 (Titanium Dioxide), CI 77492]...
''';

      final parsed = parser.parse(noisyLabel);
      expect(parsed.any((item) => item.contains('Ingredients')), isFalse);
      expect(
        parsed,
        containsAll([
          'Aqua',
          'Niacinamide [Vitamin B3]',
          '1,2-Hexanediol',
          'CI 77891 (Titanium Dioxide)',
          'CI 77492',
        ]),
      );
      expect(parsed.any((item) => item.contains('+/-')), isFalse);

      final result = engine.analyze(
        product: externalProduct(noisyLabel),
        profile: UserSkinProfile.defaultProfile,
        dictionary: kSeedIngredients,
      );

      expect(
        result.safeIngredients.map((e) => e.id),
        containsAll(['aqua', 'niacinamide', 'hexanediol', 'titanium_dioxide']),
      );
      expect(result.unknownIngredients, contains('CI 77492'));
    });

    test(
      'handles mixed Turkish/English headers and Turkish character variants',
      () {
        const turkishLabel =
            'İÇİNDEKİLER: Su, Shea Yagi, Parfüm, Sodyum Lauril Sülfat, '
            'Niasinamid (B3 Vitamini), Gliserin.';

        final result = engine.analyze(
          product: externalProduct(turkishLabel),
          profile: const UserSkinProfile(
            displayName: 'İpek',
            skinType: SkinType.sensitive,
            sensitivityLevel: SensitivityLevel.medium,
            allergens: ['parfüm', 'sülfat'],
            onboardingCompleted: true,
          ),
          dictionary: kSeedIngredients,
        );

        expect(
          result.safeIngredients.map((e) => e.id),
          containsAll(['aqua', 'shea_butter', 'niacinamide', 'glycerin']),
        );
        expect(
          result.riskyIngredients.map((e) => e.id),
          containsAll(['parfum', 'sls']),
        );
        expect(result.allergyWarnings.length, greaterThanOrEqualTo(2));
        expect(result.unknownIngredients, isEmpty);
      },
    );

    test('handles multiple allergen collisions across low, medium, and high sensitivity', () {
      const productLabel =
          'Aqua, Glycerin, Parfum (Fragrance), Methylparaben, '
          'Sodium Lauryl Sulfate, Phenoxyethanol';

      AnalysisResult runFor(SensitivityLevel level) {
        return engine.analyze(
          product: externalProduct(productLabel),
          profile: UserSkinProfile(
            displayName: 'Test',
            skinType: SkinType.combination,
            sensitivityLevel: level,
            allergens: const ['parfum', 'paraben', 'sülfat'],
            onboardingCompleted: true,
          ),
          dictionary: kSeedIngredients,
        );
      }

      final low = runFor(SensitivityLevel.low);
      final medium = runFor(SensitivityLevel.medium);
      final high = runFor(SensitivityLevel.high);

      expect(low.allergyWarnings.length, 3);
      expect(medium.allergyWarnings.length, 3);
      expect(high.allergyWarnings.length, 3);
      expect(
        high.compatibilityScore,
        lessThanOrEqualTo(medium.compatibilityScore),
      );
      expect(
        medium.compatibilityScore,
        lessThanOrEqualTo(low.compatibilityScore),
      );
      expect(low.verdict, isNot(CompatibilityVerdict.uygun));
      expect(high.verdict, CompatibilityVerdict.uygunDegil);
    });

    test('returns honest non-uygun scores for empty, punctuation-only, and unknown-only inputs', () {
      final emptyResult = engine.analyze(
        product: externalProduct('   '),
        profile: UserSkinProfile.defaultProfile,
        dictionary: kSeedIngredients,
      );
      expect(emptyResult.compatibilityScore, 0);
      expect(emptyResult.verdict, CompatibilityVerdict.insufficientData);
      expect(emptyResult.hasNoIngredients, isTrue);
      expect(emptyResult.isInsufficientData, isTrue);
      expect(
        emptyResult.summaryRecommendationTr,
        contains('geçerli bir içerik'),
      );

      final punctuationResult = engine.analyze(
        product: externalProduct('--- ;;; ... [+/-] ***'),
        profile: UserSkinProfile.defaultProfile,
        dictionary: kSeedIngredients,
      );
      expect(parser.parse('--- ;;; ... [+/-] ***'), isEmpty);
      expect(punctuationResult.compatibilityScore, 0);
      expect(punctuationResult.verdict, CompatibilityVerdict.insufficientData);
      expect(punctuationResult.hasNoIngredients, isTrue);

      final unknownOnlyResult = engine.analyze(
        product: externalProduct('Proprietary Complex X99'),
        profile: UserSkinProfile.defaultProfile,
        dictionary: kSeedIngredients,
      );
      expect(unknownOnlyResult.unknownIngredients, ['Proprietary Complex X99']);
      expect(unknownOnlyResult.compatibilityScore, 50);
      expect(unknownOnlyResult.compatibilityScore, isNot(100));
      expect(unknownOnlyResult.verdict, CompatibilityVerdict.dikkatliKullan);
      expect(unknownOnlyResult.isInsufficientData, isTrue);
      expect(unknownOnlyResult.isLowCoverage, isTrue);
      expect(
        unknownOnlyResult.summaryRecommendationTr,
        contains('sözlükte bulunamadığı'),
      );
    });

    test(
      'caps low-coverage product (1 safe + 20 unknown) below uygun threshold',
      () {
        final unknowns = List<String>.generate(
          20,
          (i) => 'UnknownBotanicalComplex${String.fromCharCode(65 + i)}',
        );
        final label = ['Aqua', ...unknowns].join(', ');
        final result = engine.analyze(
          product: externalProduct(label),
          profile: UserSkinProfile.defaultProfile,
          dictionary: kSeedIngredients,
        );

        expect(result.recognizedCount, 1);
        expect(result.totalIngredientCount, 21);
        expect(result.coverageRatio, closeTo(1 / 21, 0.001));
        expect(result.coveragePercent, 5);
        expect(result.isLowCoverage, isTrue);
        expect(result.compatibilityScore, lessThanOrEqualTo(69));
        expect(result.compatibilityScore, isNot(100));
        expect(result.verdict, isNot(CompatibilityVerdict.uygun));
        expect(
          result.scoreBreakdown.any(
            (item) => item.ingredientName == 'Kısmi İçerik Kapsamı',
          ),
          isTrue,
        );
      },
    );

    test('matches custom allergens across recognized and unknown INCI tokens with Turkish folding', () {
      const customDict = [
        Ingredient(
          id: 'aqua',
          inciName: 'Aqua',
          turkishName: 'Su',
          aliases: [],
          functionTr: 'Çözücü',
          baseSafety: SafetyLevel.safe,
          descriptionTr: 'Su.',
          beneficialFor: [],
          avoidFor: [],
          allergenGroups: [],
          comedogenicRating: 0,
        ),
        Ingredient(
          id: 'sweet_almond',
          inciName: 'Prunus Amygdalus Dulcis Oil',
          turkishName: 'Tatlı Badem Yağı',
          aliases: ['Sweet Almond Oil'],
          functionTr: 'Yumuşatıcı',
          baseSafety: SafetyLevel.safe,
          descriptionTr: 'Besleyici yağ.',
          beneficialFor: [SkinType.dry],
          avoidFor: [],
          allergenGroups: [],
          comedogenicRating: 2,
        ),
      ];

      const profile = UserSkinProfile(
        displayName: 'Test',
        skinType: SkinType.normal,
        sensitivityLevel: SensitivityLevel.medium,
        allergens: ['Lanolin', 'Propolis', 'Badem Yağı'],
        onboardingCompleted: true,
      );

      final recognizedAndUnknown = engine.analyze(
        product: externalProduct(
          'Aqua, Prunus Amygdalus Dulcis Oil, PEG-75 Lanolin, Propolis Extract',
        ),
        profile: profile,
        dictionary: customDict,
      );

      expect(
        recognizedAndUnknown.riskyIngredients.map((e) => e.id),
        contains('sweet_almond'),
      );
      expect(
        recognizedAndUnknown.allergenMatchedUnknowns,
        containsAll(['PEG-75 Lanolin', 'Propolis Extract']),
      );
      expect(recognizedAndUnknown.allergyWarnings.length, 3);
      expect(recognizedAndUnknown.compatibilityScore, lessThanOrEqualTo(65));

      // Sözlükte olmayan ama Türkçe aksanı düşürülmüş ham token da yakalanmalı ve 50'nin altına inmeli.
      final foldedUnknownOnly = engine.analyze(
        product: externalProduct(
          'Tatli Badem Yagi Ekstresi, SyntheticBaseAlpha',
        ),
        profile: profile,
        dictionary: customDict,
      );
      expect(
        foldedUnknownOnly.allergenMatchedUnknowns,
        contains('Tatli Badem Yagi Ekstresi'),
      );
      expect(foldedUnknownOnly.allergyWarnings, isNotEmpty);
      expect(foldedUnknownOnly.compatibilityScore, lessThan(50));
      expect(foldedUnknownOnly.verdict, CompatibilityVerdict.uygunDegil);
    });

    test('weights non-allergen penalties by INCI position while keeping late allergens fully penalized', () {
      const syntheticDict = [
        Ingredient(
          id: 'aqua',
          inciName: 'Aqua',
          turkishName: 'Su',
          aliases: [],
          functionTr: 'Çözücü',
          baseSafety: SafetyLevel.safe,
          descriptionTr: 'Su.',
          beneficialFor: [],
          avoidFor: [],
          allergenGroups: [],
          comedogenicRating: 0,
        ),
        Ingredient(
          id: 'risky_x',
          inciName: 'IrritantX',
          turkishName: 'Tahriş Edici X',
          aliases: [],
          functionTr: 'Aktif',
          baseSafety: SafetyLevel.risky,
          descriptionTr: 'Tahriş riski taşır.',
          beneficialFor: [],
          avoidFor: [],
          allergenGroups: [],
          comedogenicRating: 0,
        ),
        Ingredient(
          id: 'my_allergen',
          inciName: 'FragranceMix',
          turkishName: 'Koku Karışımı',
          aliases: [],
          functionTr: 'Koku',
          baseSafety: SafetyLevel.caution,
          descriptionTr: 'Alerjen koku.',
          beneficialFor: [],
          avoidFor: [],
          allergenGroups: ['parfum'],
          comedogenicRating: 0,
        ),
        ...kSeedIngredients,
      ];

      final fillerIngredients = List<Ingredient>.generate(
        20,
        (i) => Ingredient(
          id: 'neutral_$i',
          inciName: 'NeutralBase${String.fromCharCode(65 + i)}',
          turkishName: 'Nötr Baz ${String.fromCharCode(65 + i)}',
          aliases: const [],
          functionTr: 'Taşıyıcı',
          baseSafety: SafetyLevel.safe,
          descriptionTr: 'Nötr.',
          beneficialFor: const [],
          avoidFor: const [],
          allergenGroups: const [],
          comedogenicRating: 0,
        ),
      );
      final fullDict = [...syntheticDict, ...fillerIngredients];
      final fillers = fillerIngredients.map((e) => e.inciName).toList();
      final earlyRisky = engine.analyze(
        product: externalProduct(['Aqua', 'IrritantX', ...fillers].join(', ')),
        profile: UserSkinProfile.defaultProfile,
        dictionary: fullDict,
      );
      final lateRisky = engine.analyze(
        product: externalProduct(['Aqua', ...fillers, 'IrritantX'].join(', ')),
        profile: UserSkinProfile.defaultProfile,
        dictionary: fullDict,
      );

      final earlyDelta = earlyRisky.scoreBreakdown
          .firstWhere((e) => e.ingredientName == 'Tahriş Edici X')
          .delta;
      final lateDelta = lateRisky.scoreBreakdown
          .firstWhere((e) => e.ingredientName == 'Tahriş Edici X')
          .delta;
      expect(earlyDelta.abs(), greaterThan(lateDelta.abs()));
      expect(
        earlyRisky.compatibilityScore,
        lessThan(lateRisky.compatibilityScore),
      );

      // 22. sıradaki alerjen yine tam kırmızı uyarı ve <= 65 üst sınırı almalı.
      final lateAllergen = engine.analyze(
        product: externalProduct(
          ['Aqua', ...fillers, 'FragranceMix'].join(', '),
        ),
        profile: const UserSkinProfile(
          displayName: 'Test',
          skinType: SkinType.normal,
          sensitivityLevel: SensitivityLevel.medium,
          allergens: ['parfum'],
          onboardingCompleted: true,
        ),
        dictionary: fullDict,
      );
      expect(
        lateAllergen.riskyIngredients.map((e) => e.id),
        contains('my_allergen'),
      );
      expect(lateAllergen.allergyWarnings, isNotEmpty);
      expect(lateAllergen.compatibilityScore, lessThanOrEqualTo(65));
      final allergenItem = lateAllergen.scoreBreakdown.firstWhere(
        (e) => e.isAllergen && e.ingredientName == 'Koku Karışımı',
      );
      expect(allergenItem.delta, -22);
    });
  });
}
