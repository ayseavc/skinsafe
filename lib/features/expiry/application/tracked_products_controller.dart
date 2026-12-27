import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/tracked_product.dart';

/// Takvim ekranındaki SKT durum filtreleri.
enum ExpiryFilter { all, safe, expiringSoon, expired }

/// Kullanıcının uygulama içi SKT hatırlatma eşiğini yöneten AsyncNotifier.
class ExpiryWarningThresholdController extends AsyncNotifier<int> {
  static const String storageKey = 'skinsafe_expiry_warning_days_v1';
  static const List<int> supportedThresholds = [7, 15, 30];

  @override
  Future<int> build() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(storageKey);
    if (saved != null && supportedThresholds.contains(saved)) {
      return saved;
    }
    return AppConstants.expiryWarningDays;
  }

  Future<void> setThreshold(int days) async {
    if (!supportedThresholds.contains(days)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(storageKey, days);
    state = AsyncData(days);
  }
}

final expiryWarningThresholdProvider =
    AsyncNotifierProvider<ExpiryWarningThresholdController, int>(
      ExpiryWarningThresholdController.new,
    );

/// Takip edilen ürünleri (SKT/PAO) yöneten AsyncNotifier.
class TrackedProductsController extends AsyncNotifier<List<TrackedProduct>> {
  @override
  Future<List<TrackedProduct>> build() {
    return ref.read(trackedProductRepositoryProvider).getAll();
  }

  Future<void> upsert(TrackedProduct product) async {
    final repo = ref.read(trackedProductRepositoryProvider);
    await repo.upsert(product);
    final updated = await repo.getAll();
    state = AsyncData(updated);
  }

  Future<void> delete(String id) async {
    final repo = ref.read(trackedProductRepositoryProvider);
    await repo.deleteById(id);
    final updated = await repo.getAll();
    state = AsyncData(updated);
  }

  Future<void> refresh() async {
    final items = await ref.read(trackedProductRepositoryProvider).getAll();
    state = AsyncData(items);
  }

  /// Demo ve sunum kolaylığı için deterministik ID'li 3 örnek ürün yükler.
  Future<void> loadSampleProducts() async {
    final now = ref.read(clockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final repo = ref.read(trackedProductRepositoryProvider);

    final safeOpenedAt = today.subtract(const Duration(days: 20));
    final sampleSafe = TrackedProduct(
      id: 'sample_hydra_boost',
      barcode: '8680125456769',
      productName: 'Hydra Boost Nemlendirici Jel',
      brand: 'PureSkin',
      category: 'Nemlendirici',
      openedAt: safeOpenedAt,
      paoMonths: 12,
      expiryDate: TrackedProduct.calculateExpiryFromPao(safeOpenedAt, 12),
      notes: 'Sabah ve akşam temiz cilde uygulanır.',
    );

    final expiringExpiry = today.add(const Duration(days: 12));
    final sampleExpiring = TrackedProduct(
      id: 'sample_brightening_serum',
      barcode: '8680125001014',
      productName: 'Brightening Serum',
      brand: 'PureSkin',
      category: 'Serum',
      openedAt: DateTime(
        expiringExpiry.year,
        expiringExpiry.month - 6,
        expiringExpiry.day,
      ),
      paoMonths: 6,
      expiryDate: expiringExpiry,
      notes: 'Akşam rutininde güneş kremi ile desteklenir.',
    );

    final expiredExpiry = today.subtract(const Duration(days: 5));
    final sampleExpired = TrackedProduct(
      id: 'sample_acne_cleanse',
      barcode: '8680125001021',
      productName: 'Acne Cleanse Yüz Yıkama Jeli',
      brand: 'PureSkin',
      category: 'Temizleyici',
      openedAt: DateTime(
        expiredExpiry.year,
        expiredExpiry.month - 6,
        expiredExpiry.day,
      ),
      paoMonths: 6,
      expiryDate: expiredExpiry,
      notes: 'Süresi geçtiği için yenilenmesi gerekiyor.',
    );

    for (final sample in [sampleSafe, sampleExpiring, sampleExpired]) {
      await repo.upsert(sample);
    }

    final updated = await repo.getAll();
    state = AsyncData(updated);
  }
}

final trackedProductsProvider =
    AsyncNotifierProvider<TrackedProductsController, List<TrackedProduct>>(
      TrackedProductsController.new,
    );

/// `DateTime` değerini `GG.AA.YYYY` biçimine çevirir.
String formatTurkishDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}
