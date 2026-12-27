import 'package:flutter_test/flutter_test.dart';
import 'package:skinsafe/domain/models/tracked_product.dart';

void main() {
  group('TrackedProduct', () {
    test('calculates PAO expiry date safely across month end', () {
      final opened = DateTime(2026, 1, 31);
      final expiry = TrackedProduct.calculateExpiryFromPao(opened, 1);
      expect(expiry, DateTime(2026, 2, 28));
    });

    test('reports safe when more than 30 days remain', () {
      final now = DateTime(2026, 6, 1, 12);
      final product = TrackedProduct(
        id: 'p1',
        barcode: '111',
        productName: 'Nemlendirici',
        brand: 'PureSkin',
        category: 'Nemlendirici',
        openedAt: DateTime(2026, 1, 1),
        paoMonths: 12,
        expiryDate: DateTime(2026, 12, 1, 12),
      );

      expect(product.status(now: now), ExpiryStatus.safe);
      expect(product.remainingDays(now: now), greaterThan(30));
    });

    test('reports expiringSoon when 30 days or less remain', () {
      final now = DateTime(2026, 6, 1, 12);
      final product = TrackedProduct(
        id: 'p2',
        barcode: '222',
        productName: 'Serum',
        brand: 'Test',
        category: 'Serum',
        openedAt: DateTime(2026, 1, 1),
        expiryDate: DateTime(2026, 6, 20, 12),
      );

      expect(product.status(now: now), ExpiryStatus.expiringSoon);
      expect(product.remainingDays(now: now), 19);
      expect(product.remainingHours(now: now), 19 * 24);
    });

    test('reports expired when expiryDate is in the past', () {
      final now = DateTime(2026, 6, 10, 12);
      final product = TrackedProduct(
        id: 'p3',
        barcode: '333',
        productName: 'Tonik',
        brand: 'Test',
        category: 'Tonik',
        openedAt: DateTime(2025, 6, 1),
        expiryDate: DateTime(2026, 6, 9, 12),
      );

      expect(product.status(now: now), ExpiryStatus.expired);
      expect(product.remainingDays(now: now), lessThan(0));
    });

    test('round-trips JSON serialization cleanly', () {
      final original = TrackedProduct(
        id: 'p4',
        barcode: '8680125456769',
        productName: 'Hydra Boost',
        brand: 'PureSkin',
        category: 'Nemlendirici',
        openedAt: DateTime(2026, 3, 10),
        paoMonths: 12,
        expiryDate: DateTime(2027, 3, 10),
        notes: 'Sabah-akşam kullan',
      );

      final restored = TrackedProduct.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.barcode, original.barcode);
      expect(restored.paoMonths, 12);
      expect(restored.expiryDate, original.expiryDate);
      expect(restored.notes, original.notes);
    });
  });
}
