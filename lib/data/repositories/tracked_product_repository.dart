import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/tracked_product.dart';

/// SharedPreferences tabanlı takip edilen ürünler (SKT/PAO) repository'si.
class TrackedProductRepository {
  const TrackedProductRepository();

  static const String storageKey = 'skinsafe_tracked_products_v1';

  Future<List<TrackedProduct>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return <TrackedProduct>[];

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => TrackedProduct.fromJson(item as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    } catch (_) {
      return <TrackedProduct>[];
    }
  }

  Future<void> upsert(TrackedProduct product) async {
    final items = await getAll();
    final index = items.indexWhere((e) => e.id == product.id);
    if (index >= 0) {
      items[index] = product;
    } else {
      items.add(product);
    }
    await _saveAll(items);
  }

  Future<void> deleteById(String id) async {
    final items = await getAll();
    items.removeWhere((e) => e.id == id);
    await _saveAll(items);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }

  Future<void> _saveAll(List<TrackedProduct> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(storageKey, encoded);
  }
}
