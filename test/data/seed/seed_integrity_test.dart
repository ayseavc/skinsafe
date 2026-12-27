import 'package:flutter_test/flutter_test.dart';
import 'package:skinsafe/data/seed/ingredients_seed.dart';
import 'package:skinsafe/data/seed/products_seed.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/domain/services/skin_analysis_engine.dart';

void main() {
  group('Seed data integrity', () {
    test(
      'contains at least 65 unique INCI ingredients with required fields',
      () {
        expect(kSeedIngredients.length, greaterThanOrEqualTo(65));

        final ids = <String>{};
        for (final ingredient in kSeedIngredients) {
          expect(
            ids.add(ingredient.id),
            isTrue,
            reason: 'Duplicate id: ${ingredient.id}',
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
