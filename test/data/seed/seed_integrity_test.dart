import 'package:flutter_test/flutter_test.dart';
import 'package:skinsafe/data/repositories/ingredient_repository.dart';
import 'package:skinsafe/data/seed/ingredients_seed.dart';
import 'package:skinsafe/data/seed/products_seed.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/domain/services/skin_analysis_engine.dart';

void main() {
  group('Seed data integrity', () {
    test(
      'contains at least 205 unique INCI ingredients with required fields',
      () {
        expect(kSeedIngredients.length, greaterThanOrEqualTo(205));

        final ids = <String>{};
        final inciNames = <String>{};
        for (final ingredient in kSeedIngredients) {
          expect(
            ids.add(ingredient.id),
            isTrue,
            reason: 'Duplicate id: ${ingredient.id}',
          );
          expect(
            inciNames.add(ingredient.inciName.trim().toLowerCase()),
            isTrue,
            reason: 'Duplicate inciName: ${ingredient.inciName}',
          );
          expect(ingredient.inciName.trim(), isNotEmpty);
          expect(ingredient.turkishName.trim(), isNotEmpty);
          expect(ingredient.functionTr.trim(), isNotEmpty);
          expect(ingredient.descriptionTr.trim(), isNotEmpty);
          expect(ingredient.comedogenicRating, inInclusiveRange(0, 5));
        }

        // Her üç güvenlik kategorisi de temsil edilmeli
        expect(
          kSeedIngredients.any((e) => e.baseSafety == SafetyLevel.safe),
          isTrue,
        );
        expect(
          kSeedIngredients.any((e) => e.baseSafety == SafetyLevel.caution),
          isTrue,
        );
        expect(
          kSeedIngredients.any((e) => e.baseSafety == SafetyLevel.risky),
          isTrue,
        );
      },
    );

    test('recognizes all 9 previously missing common cosmetic ingredients and achieves high external coverage', () {
      final repo = IngredientRepository();
      const mandatory = [
        'Xanthan Gum',
        'Citric Acid',
        'Carbomer',
        'Propanediol',
        'Sodium Benzoate',
        'Ethylhexylglycerin',
        'Glyceryl Stearate',
        'Stearic Acid',
        'Mineral Oil',
      ];

      for (final inci in mandatory) {
        expect(
          repo.findByInciOrAlias(inci),
          isNotNull,
          reason: 'Missing common ingredient: $inci',
        );
      }

      const engine = SkinAnalysisEngine();
      const realWorldLabel = Product(
        barcode: '4000000099991',
        name: 'Dış Pazar Bariyer Kremi',
        brand: 'ExternalDerm',
        category: 'Nemlendirici',
        rawIngredientsText:
            'Aqua, Glycerin, Propanediol, Caprylic/Capric Triglyceride, '
            'Glyceryl Stearate, Stearic Acid, Cetearyl Alcohol, Mineral Oil, '
            'Xanthan Gum, Carbomer, Citric Acid, Sodium Benzoate, '
            'Phenoxyethanol, Ethylhexylglycerin, Disodium EDTA, Panthenol, '
            'Sodium Hyaluronate, Tocopheryl Acetate, Niacinamide, '
            'RareBrandComplexZ',
        ingredientNames: [],
        source: ProductSource.openBeautyFacts,
      );

      final analysis = engine.analyze(
        product: realWorldLabel,
        profile: UserSkinProfile.defaultProfile,
        dictionary: kSeedIngredients,
        dictionaryIndex: repo.dictionaryIndex,
      );
      expect(analysis.coverageRatio, greaterThanOrEqualTo(0.8));
    });

    test('applies EU regulation nuance to Methylparaben and Propylparaben while preserving allergen alert', () {
      const engine = SkinAnalysisEngine();
      const product = Product(
        barcode: '4000000088882',
        name: 'Paraben Nüans Test Kremi',
        brand: 'EULab',
        category: 'Nemlendirici',
        rawIngredientsText: 'Aqua, Glycerin, Methylparaben, Propylparaben',
        ingredientNames: [],
      );

      final generalResult = engine.analyze(
        product: product,
        profile: const UserSkinProfile(
          displayName: 'Genel',
          skinType: SkinType.normal,
          sensitivityLevel: SensitivityLevel.medium,
          allergens: [],
          onboardingCompleted: true,
        ),
        dictionary: kSeedIngredients,
      );
      expect(
        generalResult.cautionIngredients.map((e) => e.id),
        containsAll(['methylparaben', 'propylparaben']),
      );
      expect(generalResult.riskyIngredients, isEmpty);
      expect(generalResult.allergyWarnings, isEmpty);

      final allergenResult = engine.analyze(
        product: product,
        profile: const UserSkinProfile(
          displayName: 'Alerjik',
          skinType: SkinType.normal,
          sensitivityLevel: SensitivityLevel.medium,
          allergens: ['paraben'],
          onboardingCompleted: true,
        ),
        dictionary: kSeedIngredients,
      );
      expect(
        allergenResult.riskyIngredients.map((e) => e.id),
        containsAll(['methylparaben', 'propylparaben']),
      );
      expect(allergenResult.allergyWarnings.length, 2);
      expect(allergenResult.compatibilityScore, lessThanOrEqualTo(65));
    });

    test(
      'contains at least 42 unique products including required demo items',
      () {
        expect(kSeedProducts.length, greaterThanOrEqualTo(42));

        final barcodes = <String>{};
        for (final product in kSeedProducts) {
          expect(
            barcodes.add(product.barcode),
            isTrue,
            reason: 'Duplicate barcode: ${product.barcode}',
          );
          expect(product.name.trim(), isNotEmpty);
          expect(product.brand.trim(), isNotEmpty);
          expect(product.category.trim(), isNotEmpty);
          expect(product.rawIngredientsText.trim(), isNotEmpty);
        }

        // Zorunlu demo ürünleri
        expect(
          kSeedProducts.any(
            (p) =>
                p.barcode == '8680125456769' &&
                p.name == 'Hydra Boost Nemlendirici Jel',
          ),
          isTrue,
        );
        expect(
          kSeedProducts.any(
            (p) =>
                p.barcode == '3337875597197' &&
                p.name == 'CeraVe Foaming Cleanser',
          ),
          isTrue,
        );
        expect(kSeedProducts.any((p) => p.name == 'Brightening Serum'), isTrue);
        expect(
          kSeedProducts.any((p) => p.name == 'Acne Cleanse Yüz Yıkama Jeli'),
          isTrue,
        );
        expect(
          kSeedProducts.any((p) => p.name == 'Daily Sun Cream SPF 50'),
          isTrue,
        );
      },
    );

    test('every seed product analyzes cleanly without unknown ingredients', () {
      const engine = SkinAnalysisEngine();
      const profile = UserSkinProfile(
        displayName: 'Test',
        skinType: SkinType.sensitive,
        sensitivityLevel: SensitivityLevel.medium,
        allergens: ['parfüm'],
        onboardingCompleted: true,
      );

      for (final product in kSeedProducts) {
        final result = engine.analyze(
          product: product,
          profile: profile,
          dictionary: kSeedIngredients,
        );
        expect(result.compatibilityScore, inInclusiveRange(0, 100));
        expect(result.skinTypeFitScore, inInclusiveRange(0, 100));
        expect(result.sensitiveSkinFitScore, inInclusiveRange(0, 100));
        expect(result.summaryRecommendationTr.trim(), isNotEmpty);
        expect(
          result.unknownIngredients,
          isEmpty,
          reason:
              '${product.name} (${product.barcode}) has unknown ingredients: '
              '${result.unknownIngredients}',
        );
      }
    });
  });
}
