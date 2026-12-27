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
      expect(emptyResult.verdict, CompatibilityVerdict.uygunDegil);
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
      expect(punctuationResult.verdict, CompatibilityVerdict.uygunDegil);

      final unknownOnlyResult = engine.analyze(
        product: externalProduct('Proprietary Complex X99'),
        profile: UserSkinProfile.defaultProfile,
        dictionary: kSeedIngredients,
      );
      expect(unknownOnlyResult.unknownIngredients, ['Proprietary Complex X99']);
      expect(unknownOnlyResult.compatibilityScore, 50);
      expect(unknownOnlyResult.compatibilityScore, isNot(100));
      expect(unknownOnlyResult.verdict, CompatibilityVerdict.dikkatliKullan);
      expect(
        unknownOnlyResult.summaryRecommendationTr,
        contains('sözlükte bulunamadığı'),
      );
    });
  });
}
