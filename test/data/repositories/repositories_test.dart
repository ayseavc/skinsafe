import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/data/repositories/ingredient_repository.dart';
import 'package:skinsafe/data/repositories/product_repository.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/data/repositories/scan_history_repository.dart';
import 'package:skinsafe/data/repositories/tracked_product_repository.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/domain/services/skin_analysis_engine.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('IngredientRepository', () {
    test('finds ingredients by alias, Turkish name, and safety filter', () {
      final repo = IngredientRepository();

      expect(repo.findByInciOrAlias('Water')?.id, 'aqua');
      expect(repo.findByInciOrAlias('Fragrance')?.id, 'parfum');
      expect(repo.findByInciOrAlias('Vitamin B3')?.id, 'niacinamide');

      final risky = repo.filterBySafety(SafetyLevel.risky);
      expect(risky, isNotEmpty);
      expect(risky.every((e) => e.baseSafety == SafetyLevel.risky), isTrue);

      final searchHit = repo.search('gliserin');
      expect(searchHit.any((e) => e.id == 'glycerin'), isTrue);
    });
  });

  group('ProductRepository', () {
    test('finds by barcode, searches, caches, and ranks recommendations', () {
      final productRepo = ProductRepository();
      final ingredientRepo = IngredientRepository();
      const engine = SkinAnalysisEngine();

      final hydra = productRepo.findByBarcode('8680125456769');
      expect(hydra?.name, 'Hydra Boost Nemlendirici Jel');

      expect(productRepo.findByBarcode('9999999999999'), isNull);
      expect(productRepo.getCategories(), contains('Nemlendirici'));

      final recs = productRepo.getRecommendations(
        profile: const UserSkinProfile(
          displayName: 'Ayşe',
          skinType: SkinType.oily,
          sensitivityLevel: SensitivityLevel.high,
          allergens: ['parfüm'],
          onboardingCompleted: true,
        ),
        dictionary: ingredientRepo.getAll(),
        engine: engine,
        limit: 5,
      );

      expect(recs.length, 5);
      for (var i = 0; i < recs.length - 1; i++) {
        expect(
          recs[i].compatibilityScore,
          greaterThanOrEqualTo(recs[i + 1].compatibilityScore),
        );
      }

      productRepo.addOrCacheProduct(
        const Product(
          barcode: '1112223334445',
          name: 'Cached Serum',
          brand: 'RemoteBrand',
          category: 'Serum',
          rawIngredientsText: 'Aqua, Glycerin',
          ingredientNames: ['Aqua', 'Glycerin'],
          source: ProductSource.openBeautyFacts,
        ),
      );
      expect(productRepo.findByBarcode('1112223334445')?.name, 'Cached Serum');
    });
  });

  group('SharedPreferences repositories', () {
    test('ProfileRepository saves, loads, and clears profile', () async {
      const repo = ProfileRepository();

      final initial = await repo.loadProfile();
      expect(initial.onboardingCompleted, isFalse);

      const updated = UserSkinProfile(
        displayName: 'Elif',
        skinType: SkinType.combination,
        sensitivityLevel: SensitivityLevel.high,
        allergens: ['parfüm', 'alkol'],
        onboardingCompleted: true,
      );
      await repo.saveProfile(updated);

      final loaded = await repo.loadProfile();
      expect(loaded.displayName, 'Elif');
      expect(loaded.skinType, SkinType.combination);
      expect(loaded.sensitivityLevel, SensitivityLevel.high);
      expect(loaded.allergens, ['parfüm', 'alkol']);
      expect(loaded.onboardingCompleted, isTrue);

      await repo.clearProfile();
      expect((await repo.loadProfile()).onboardingCompleted, isFalse);
    });

    test(
      'TrackedProductRepository performs upsert, list, and delete',
      () async {
        const repo = TrackedProductRepository();

        final first = TrackedProduct(
          id: 't1',
          barcode: '8680125456769',
          productName: 'Hydra Boost',
          brand: 'PureSkin',
          category: 'Nemlendirici',
          openedAt: DateTime(2026, 1, 1),
          paoMonths: 12,
          expiryDate: DateTime(2027, 1, 1),
        );
        await repo.upsert(first);
        expect((await repo.getAll()).length, 1);

        await repo.upsert(first.copyWith(notes: 'Akşam rutini'));
        final items = await repo.getAll();
        expect(items.length, 1);
        expect(items.first.notes, 'Akşam rutini');

        await repo.deleteById('t1');
        expect(await repo.getAll(), isEmpty);
      },
    );

    test(
      'ScanHistoryRepository adds, sorts newest first, deletes, clears',
      () async {
        const repo = ScanHistoryRepository();

        await repo.addEntry(
          ScanHistoryEntry(
            id: 's1',
            barcode: '111',
            productName: 'Eski Ürün',
            brand: 'A',
            compatibilityScore: 70,
            verdict: CompatibilityVerdict.dikkatliKullan,
            scannedAt: DateTime(2026, 1, 1),
          ),
        );
        await repo.addEntry(
          ScanHistoryEntry(
            id: 's2',
            barcode: '222',
            productName: 'Yeni Ürün',
            brand: 'B',
            compatibilityScore: 95,
            verdict: CompatibilityVerdict.uygun,
            scannedAt: DateTime(2026, 2, 1),
          ),
        );

        final history = await repo.getAll();
        expect(history.map((e) => e.id).toList(), ['s2', 's1']);

        await repo.deleteById('s2');
        expect((await repo.getAll()).map((e) => e.id).toList(), ['s1']);

        await repo.clear();
        expect(await repo.getAll(), isEmpty);
      },
    );
  });
}
