import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';
import '../../domain/models/product.dart';
import '../../domain/services/inci_parser.dart';

/// Uzak ürün önbelleği arayüzü (test edilebilirlik için).
abstract interface class RemoteProductCache {
  Future<Product?> findByBarcode(String barcode);
}

/// Supabase `products` tablosu üzerinden ürün arayan veri kaynağı.
class SupabaseProductDataSource implements RemoteProductCache {
  SupabaseProductDataSource({InciParser? parser, this.client})
    : _parser = parser ?? const InciParser();

  final InciParser _parser;
  final SupabaseClient? client;

  @override
  Future<Product?> findByBarcode(String barcode) async {
    final cleaned = barcode.trim();
    if (cleaned.isEmpty) return null;

    final activeClient =
        client ??
        (SupabaseConfig.isInitialized ? Supabase.instance.client : null);
    if (activeClient == null) return null;

    try {
      final row = await activeClient
          .from('products')
          .select()
          .eq('barcode', cleaned)
          .maybeSingle();

      if (row == null) return null;

      final rawText = row['raw_ingredients_text'] as String? ?? '';
      return Product(
        barcode: row['barcode'] as String? ?? cleaned,
        name: row['name'] as String? ?? '',
        brand: row['brand'] as String? ?? '',
        category: row['category'] as String? ?? 'Genel',
        rawIngredientsText: rawText,
        ingredientNames: _parser.parse(rawText),
        imageUrl: Product.sanitizeImageUrl(row['image_url'] as String?),
        source: ProductSource.supabase,
      );
    } catch (_) {
      return null;
    }
  }
}
