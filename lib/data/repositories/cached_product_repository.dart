import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/product.dart';
import '../../domain/services/barcode_payload_parser.dart';

/// Kalıcı yerel ürün önbelleği arayüzü (test edilebilirlik için).
abstract interface class ProductCacheStore {
  Future<Product?> findByBarcode(String barcode);

  Future<Product?> findByAnyCandidate(List<String> candidates);

  Future<void> saveProduct(Product product, {String? overrideKey});

  Future<List<Product>> getAll();
}

/// SharedPreferences tabanlı öğrenen yerel ürün önbelleği.
class CachedProductRepository implements ProductCacheStore {
  const CachedProductRepository();

  static const String storageKey = 'skinsafe_cached_products_v1';
  static const int maxEntries = 250;

  @override
  Future<List<Product>> getAll() async {
    final entries = await _readEntries();
    return entries.map((e) => e.product).toList();
  }

  @override
  Future<Product?> findByBarcode(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return null;
    final candidates = BarcodePayloadParser.buildLookupCandidates(trimmed);
    return findByAnyCandidate(<String>{trimmed, ...candidates}.toList());
  }

  @override
  Future<Product?> findByAnyCandidate(List<String> candidates) async {
    final querySet = <String>{};
    for (final candidate in candidates) {
      final trimmed = candidate.trim();
      if (trimmed.isEmpty) continue;
      querySet.add(trimmed);
      querySet.addAll(BarcodePayloadParser.buildLookupCandidates(trimmed));
    }
    if (querySet.isEmpty) return null;

    final entries = await _readEntries();
    for (final entry in entries) {
      if (querySet.contains(entry.key)) {
        return entry.product;
      }
      final storedBarcode = entry.product.barcode.trim();
      if (storedBarcode.isEmpty) continue;
      if (querySet.contains(storedBarcode)) {
        return entry.product;
      }
      final storedCandidates = BarcodePayloadParser.buildLookupCandidates(
        storedBarcode,
      );
      if (storedCandidates.any(querySet.contains)) {
        return entry.product;
      }
    }
    return null;
  }

  @override
  Future<void> saveProduct(Product product, {String? overrideKey}) async {
    final rawKey = (overrideKey ?? product.barcode).trim();
    if (rawKey.isEmpty) return;

    final normalizedKey = rawKey.startsWith('manual_')
        ? rawKey
        : (BarcodePayloadParser.parse(rawKey).primaryBarcode ?? rawKey);
    final entries = await _readEntries();
    final keyCandidates = normalizedKey.startsWith('manual_')
        ? <String>{normalizedKey}
        : <String>{
            normalizedKey,
            ...BarcodePayloadParser.buildLookupCandidates(normalizedKey),
          };

    entries.removeWhere((entry) => keyCandidates.contains(entry.key));
    entries.insert(0, _CachedEntry(key: normalizedKey, product: product));
    if (entries.length > maxEntries) {
      entries.removeRange(maxEntries, entries.length);
    }
    await _saveEntries(entries);
  }

  Future<List<_CachedEntry>> _readEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return <_CachedEntry>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return <_CachedEntry>[];
      final results = <_CachedEntry>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final productJson = item['product'];
          final key = item['key'] as String?;
          if (key != null &&
              key.trim().isNotEmpty &&
              productJson is Map<String, dynamic>) {
            results.add(
              _CachedEntry(
                key: key.trim(),
                product: Product.fromJson(productJson),
              ),
            );
          }
        }
      }
      return results;
    } catch (_) {
      return <_CachedEntry>[];
    }
  }

  Future<void> _saveEntries(List<_CachedEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode([
      for (final entry in entries)
        {'key': entry.key, 'product': entry.product.toJson()},
    ]);
    await prefs.setString(storageKey, encoded);
  }
}

class _CachedEntry {
  const _CachedEntry({required this.key, required this.product});

  final String key;
  final Product product;
}
