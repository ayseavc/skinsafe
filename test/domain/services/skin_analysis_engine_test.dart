import 'package:flutter_test/flutter_test.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/domain/services/skin_analysis_engine.dart';

void main() {
  const engine = SkinAnalysisEngine();

  const dictionary = [
    Ingredient(
      id: 'aqua',
      inciName: 'Aqua',
      turkishName: 'Su',
      aliases: ['Water'],
      functionTr: 'Çözücü',
      baseSafety: SafetyLevel.safe,
      descriptionTr: 'Temel çözücü.',
      beneficialFor: [],
      avoidFor: [],
      allergenGroups: [],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'niacinamide',
      inciName: 'Niacinamide',
      turkishName: 'Niasinamid',
      aliases: ['Vitamin B3'],
      functionTr: 'Aktif bileşen',
      baseSafety: SafetyLevel.safe,
      descriptionTr: 'Sebum dengeleyici.',
      beneficialFor: [SkinType.oily, SkinType.acneProne, SkinType.combination],
      avoidFor: [],
      allergenGroups: [],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'hyaluronic_acid',
      inciName: 'Sodium Hyaluronate',
      turkishName: 'Hyaluronik Asit',
      aliases: ['Hyaluronic Acid'],
      functionTr: 'Nemlendirici',
      baseSafety: SafetyLevel.safe,
      descriptionTr: 'Su tutucu.',
      beneficialFor: [SkinType.dry, SkinType.sensitive, SkinType.normal],
      avoidFor: [],
      allergenGroups: [],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'coconut_oil',
      inciName: 'Cocos Nucifera Oil',
      turkishName: 'Hindistan Cevizi Yağı',
      aliases: ['Coconut Oil'],
      functionTr: 'Nemlendirici',
      baseSafety: SafetyLevel.caution,
      descriptionTr: 'Yüksek komedojenik yağ.',
      beneficialFor: [SkinType.dry],
      avoidFor: [SkinType.oily, SkinType.acneProne],
      allergenGroups: [],
      comedogenicRating: 4,
    ),
    Ingredient(
      id: 'parfum',
      inciName: 'Parfum',
      turkishName: 'Parfüm',
      aliases: ['Fragrance'],
      functionTr: 'Koku verici',
      baseSafety: SafetyLevel.caution,
      descriptionTr: 'Koku verici alerjen.',
      beneficialFor: [],
      avoidFor: [SkinType.sensitive],
      allergenGroups: ['parfum'],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'alcohol_denat',
      inciName: 'Alcohol Denat.',
      turkishName: 'Denatüre Alkol',
      aliases: ['Alcohol Denat'],
      functionTr: 'Çözücü',
      baseSafety: SafetyLevel.caution,
      descriptionTr: 'Kurutucu olabilir.',
      beneficialFor: [],
      avoidFor: [SkinType.dry, SkinType.sensitive],
      allergenGroups: ['alkol'],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'methylparaben',
      inciName: 'Methylparaben',
      turkishName: 'Metilparaben',
      aliases: [],
      functionTr: 'Koruyucu',
      baseSafety: SafetyLevel.risky,
      descriptionTr: 'Tartışmalı koruyucu.',
      beneficialFor: [],
      avoidFor: [SkinType.sensitive],
      allergenGroups: ['paraben', 'koruyucu'],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'formaldehyde',
      inciName: 'Formaldehyde',
      turkishName: 'Formaldehit',
      aliases: [],
      functionTr: 'Koruyucu',
      baseSafety: SafetyLevel.risky,
      descriptionTr: 'Güçlü tahriş edici.',
      beneficialFor: [],
      avoidFor: [SkinType.sensitive, SkinType.dry],
      allergenGroups: ['koruyucu', 'formaldehit'],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'sls',
      inciName: 'Sodium Lauryl Sulfate',
      turkishName: 'Sodyum Lauril Sülfat',
      aliases: ['SLS'],
      functionTr: 'Yüzey aktif madde',
      baseSafety: SafetyLevel.risky,
      descriptionTr: 'Agresif temizleyici.',
      beneficialFor: [],
      avoidFor: [SkinType.dry, SkinType.sensitive],
      allergenGroups: ['sulfat'],
      comedogenicRating: 1,
    ),
    Ingredient(
      id: 'mi',
      inciName: 'Methylisothiazolinone',
      turkishName: 'Metilizotiazolinon',
      aliases: [],
      functionTr: 'Koruyucu',
      baseSafety: SafetyLevel.risky,
      descriptionTr: 'Alerjen koruyucu.',
      beneficialFor: [],
      avoidFor: [SkinType.sensitive],
      allergenGroups: ['koruyucu'],
      comedogenicRating: 0,
    ),
    Ingredient(
      id: 'oxybenzone',
      inciName: 'Oxybenzone',
      turkishName: 'Oksibenzon',
      aliases: ['Benzophenone-3'],
      functionTr: 'UV filtresi',
      baseSafety: SafetyLevel.risky,
      descriptionTr: 'Tartışmalı kimyasal filtre.',
      beneficialFor: [],
      avoidFor: [SkinType.sensitive],
      allergenGroups: [],
      comedogenicRating: 0,
    ),
  ];

  Product makeProduct(String rawIngredients) => Product(
    barcode: '1234567890123',
    name: 'Test Ürün',
    brand: 'TestMarka',
    category: 'Nemlendirici',
    rawIngredientsText: rawIngredients,
    ingredientNames: const [],
  );

  group('SkinAnalysisEngine', () {
    test('gives high uygun score for clean beneficial product', () {
      const profile = UserSkinProfile(
        displayName: 'Ayşe',
        skinType: SkinType.oily,
        sensitivityLevel: SensitivityLevel.medium,
        allergens: [],
        onboardingCompleted: true,
      );

      final result = engine.analyze(
        product: makeProduct('Aqua, Niacinamide, Hyaluronic Acid'),
        profile: profile,
        dictionary: dictionary,
      );

      expect(result.compatibilityScore, 100);
      expect(result.verdict, CompatibilityVerdict.uygun);
      expect(result.riskyIngredients, isEmpty);
      expect(result.allergyWarnings, isEmpty);
      expect(result.summaryRecommendationTr, contains('yağlı'));
    });

    test('penalizes comedogenic coconut oil heavily for acne-prone skin', () {
      const acneProfile = UserSkinProfile(
        displayName: 'Deniz',
        skinType: SkinType.acneProne,
        sensitivityLevel: SensitivityLevel.medium,
        allergens: [],
        onboardingCompleted: true,
      );
      const dryProfile = UserSkinProfile(
        displayName: 'Ece',
        skinType: SkinType.dry,
        sensitivityLevel: SensitivityLevel.medium,
        allergens: [],
        onboardingCompleted: true,
      );

      final product = makeProduct('Aqua, Cocos Nucifera Oil');
      final acneResult = engine.analyze(
        product: product,
        profile: acneProfile,
        dictionary: dictionary,
      );
      final dryResult = engine.analyze(
        product: product,
        profile: dryProfile,
        dictionary: dictionary,
      );

      expect(
        acneResult.compatibilityScore,
        lessThan(dryResult.compatibilityScore),
      );
      expect(acneResult.skinTypeFitScore, lessThan(dryResult.skinTypeFitScore));
      expect(acneResult.cautionIngredients.map((e) => e.id), ['coconut_oil']);
    });

    test('flags allergen collision as risky and adds Turkish warning', () {
      const profile = UserSkinProfile(
        displayName: 'Zeynep',
        skinType: SkinType.normal,
        sensitivityLevel: SensitivityLevel.medium,
        allergens: ['parfüm'],
        onboardingCompleted: true,
      );

      final result = engine.analyze(
        product: makeProduct('Aqua, Parfum (Fragrance)'),
        profile: profile,
        dictionary: dictionary,
      );

      expect(result.riskyIngredients.map((e) => e.id), contains('parfum'));
      expect(result.allergyWarnings, isNotEmpty);
      expect(result.allergyWarnings.first, contains('parfüm'));
      expect(result.compatibilityScore, lessThanOrEqualTo(65));
      expect(result.verdict, isNot(CompatibilityVerdict.uygun));
    });

    test(
      'applies higher penalty for high sensitivity than low sensitivity',
      () {
        const highProfile = UserSkinProfile(
          displayName: 'A',
          skinType: SkinType.combination,
          sensitivityLevel: SensitivityLevel.high,
          allergens: [],
          onboardingCompleted: true,
        );
        const lowProfile = UserSkinProfile(
          displayName: 'B',
          skinType: SkinType.combination,
          sensitivityLevel: SensitivityLevel.low,
          allergens: [],
          onboardingCompleted: true,
        );

        final product = makeProduct('Aqua, Parfum, Alcohol Denat.');
        final highResult = engine.analyze(
          product: product,
          profile: highProfile,
          dictionary: dictionary,
        );
        final lowResult = engine.analyze(
          product: product,
          profile: lowProfile,
          dictionary: dictionary,
        );

        expect(
          highResult.compatibilityScore,
          lessThan(lowResult.compatibilityScore),
        );
        expect(
          highResult.sensitiveSkinFitScore,
          lessThan(lowResult.sensitiveSkinFitScore),
        );
      },
    );

    test('sensitive skin receives extra penalty on fragrance and alcohol', () {
      const sensitiveProfile = UserSkinProfile(
        displayName: 'S',
        skinType: SkinType.sensitive,
        sensitivityLevel: SensitivityLevel.medium,
        allergens: [],
        onboardingCompleted: true,
      );
      const normalProfile = UserSkinProfile(
        displayName: 'N',
        skinType: SkinType.normal,
        sensitivityLevel: SensitivityLevel.medium,
        allergens: [],
        onboardingCompleted: true,
      );

      final product = makeProduct('Aqua, Parfum, Alcohol Denat.');
      final sensitiveResult = engine.analyze(
        product: product,
        profile: sensitiveProfile,
        dictionary: dictionary,
      );
      final normalResult = engine.analyze(
        product: product,
        profile: normalProfile,
        dictionary: dictionary,
      );

      expect(
        sensitiveResult.compatibilityScore,
        lessThan(normalResult.compatibilityScore),
      );
    });

    test('clamps score at 0 and returns uygunDegil for many risky items', () {
      const profile = UserSkinProfile(
        displayName: 'X',
        skinType: SkinType.sensitive,
        sensitivityLevel: SensitivityLevel.high,
        allergens: ['paraben', 'sülfat', 'parfüm'],
        onboardingCompleted: true,
      );

      final result = engine.analyze(
        product: makeProduct(
          'Methylparaben, Formaldehyde, Sodium Lauryl Sulfate, '
          'Methylisothiazolinone, Oxybenzone, Parfum, Alcohol Denat.',
        ),
        profile: profile,
        dictionary: dictionary,
      );

      expect(result.compatibilityScore, 0);
      expect(result.skinTypeFitScore, inInclusiveRange(0, 100));
      expect(result.sensitiveSkinFitScore, inInclusiveRange(0, 100));
      expect(result.verdict, CompatibilityVerdict.uygunDegil);
    });

    test('classifies verdict thresholds accurately (75 / 50 boundaries)', () {
      expect(CompatibilityVerdict.fromScore(100), CompatibilityVerdict.uygun);
      expect(CompatibilityVerdict.fromScore(75), CompatibilityVerdict.uygun);
      expect(
        CompatibilityVerdict.fromScore(74),
        CompatibilityVerdict.dikkatliKullan,
      );
      expect(
        CompatibilityVerdict.fromScore(50),
        CompatibilityVerdict.dikkatliKullan,
      );
      expect(
        CompatibilityVerdict.fromScore(49),
        CompatibilityVerdict.uygunDegil,
      );
      expect(
        CompatibilityVerdict.fromScore(0),
        CompatibilityVerdict.uygunDegil,
      );
    });

    test(
      'falls back to product.ingredientNames when rawIngredientsText is empty',
      () {
        final product = Product(
          barcode: '000',
          name: 'Manuel',
          brand: 'Marka',
          category: 'Serum',
          rawIngredientsText: '',
          ingredientNames: const ['Aqua', 'Niacinamide'],
        );

        final result = engine.analyze(
          product: product,
          profile: UserSkinProfile.defaultProfile,
          dictionary: dictionary,
        );

        expect(result.safeIngredients.length, 2);
        expect(result.verdict, CompatibilityVerdict.uygun);
      },
    );
  });
}
