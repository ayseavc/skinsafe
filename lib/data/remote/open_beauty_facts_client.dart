import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/product.dart';
import '../../domain/services/inci_parser.dart';

/// Open Beauty Facts API v2 istemcisi.
class OpenBeautyFactsClient {
  OpenBeautyFactsClient({
    http.Client? httpClient,
    InciParser? parser,
    this.timeout = const Duration(seconds: 8),
  }) : _httpClient = httpClient ?? http.Client(),
       _parser = parser ?? const InciParser();

  static const String openBeautyFactsBaseUrl =
      'https://world.openbeautyfacts.org/api/v2/product';
  static const String openProductsFactsBaseUrl =
      'https://world.openproductsfacts.org/api/v2/product';
  static const String openFoodFactsBaseUrl =
      'https://world.openfoodfacts.org/api/v2/product';
  static const String baseUrl = openBeautyFactsBaseUrl;
  static const String userAgent = 'SkinSafe/1.0 (Flutter)';

  final http.Client _httpClient;
  final InciParser _parser;
  final Duration timeout;

  /// Barkoda göre ürün bilgisini çeker; bulunamazsa veya hata oluşursa `null` döner.
  Future<Product?> fetchProductByBarcode(
    String barcode, {
    String? baseUrlOverride,
    ProductSource source = ProductSource.openBeautyFacts,
  }) async {
    final cleaned = barcode.trim();
    if (cleaned.isEmpty) return null;

    final resolvedBaseUrl = baseUrlOverride ?? baseUrl;
    final uri = Uri.parse(
      '$resolvedBaseUrl/${Uri.encodeComponent(cleaned)}.json',
    );
    try {
      final response = await _httpClient
          .get(
            uri,
            headers: const {
              'User-Agent': userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(timeout);

      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;

      final status = decoded['status'];
      if (status != 1) return null;

      final rawProduct = decoded['product'];
      if (rawProduct is! Map<String, dynamic>) return null;

      final name = _firstNonEmpty([
        rawProduct['product_name_tr'],
        rawProduct['product_name'],
        rawProduct['product_name_en'],
        rawProduct['generic_name'],
      ]);
      if (name == null) return null;

      final brand =
          _firstNonEmpty([rawProduct['brands']])?.split(',').first.trim() ??
          'Bilinmeyen Marka';

      final category =
          _firstNonEmpty([rawProduct['categories']])?.split(',').first.trim() ??
          'Genel';

      final imageUrl = _firstValidHttpsUrl([
        rawProduct['image_front_url'],
        rawProduct['image_url'],
      ]);

      final rawIngredients =
          _firstNonEmpty([
            rawProduct['ingredients_text'],
            rawProduct['ingredients_text_en'],
            rawProduct['ingredients_text_tr'],
          ]) ??
          '';

      return Product(
        barcode: cleaned,
        name: name,
        brand: brand.isEmpty ? 'Bilinmeyen Marka' : brand,
        category: category.isEmpty ? 'Genel' : category,
        rawIngredientsText: rawIngredients,
        ingredientNames: _parser.parse(rawIngredients),
        imageUrl: imageUrl,
        source: source,
      );
    } on TimeoutException {
      return null;
    } catch (_) {
      return null;
    }
  }

  String? _firstValidHttpsUrl(List<dynamic> candidates) {
    for (final item in candidates) {
      if (item is String) {
        final sanitized = Product.sanitizeImageUrl(item);
        if (sanitized != null) return sanitized;
      }
    }
    return null;
  }

  String? _firstNonEmpty(List<dynamic> candidates) {
    for (final item in candidates) {
      if (item is String && item.trim().isNotEmpty) {
        return item.trim();
      }
    }
    return null;
  }
}
