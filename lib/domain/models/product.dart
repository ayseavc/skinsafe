/// Ürün bilgisinin kaynağı.
enum ProductSource {
  localSeed,
  supabase,
  openBeautyFacts,
  openProductsFacts,
  openFoodFacts,
  manual;

  static ProductSource fromKey(String? key) {
    return switch (key?.trim().toLowerCase()) {
      'supabase' => ProductSource.supabase,
      'openbeautyfacts' || 'open_beauty_facts' => ProductSource.openBeautyFacts,
      'openproductsfacts' ||
      'open_products_facts' => ProductSource.openProductsFacts,
      'openfoodfacts' || 'open_food_facts' => ProductSource.openFoodFacts,
      'manual' => ProductSource.manual,
      _ => ProductSource.localSeed,
    };
  }
}

/// Cilt bakım ürünü modeli.
class Product {
  const Product({
    required this.barcode,
    required this.name,
    required this.brand,
    required this.category,
    required this.rawIngredientsText,
    required this.ingredientNames,
    this.imageUrl,
    this.source = ProductSource.localSeed,
  });

  final String barcode;
  final String name;
  final String brand;
  final String category;
  final String rawIngredientsText;
  final List<String> ingredientNames;
  final String? imageUrl;
  final ProductSource source;

  /// Ürünün analiz edilebilir ham veya ayrıştırılmış içerik verisi olup olmadığı.
  bool get hasIngredients =>
      rawIngredientsText.trim().isNotEmpty || ingredientNames.isNotEmpty;

  /// Yalnızca geçerli `https://` şemalı görsel URL'lerini kabul eder.
  static String? sanitizeImageUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.trim().isEmpty) {
      return null;
    }
    return uri.toString();
  }

  Product copyWith({
    String? barcode,
    String? name,
    String? brand,
    String? category,
    String? rawIngredientsText,
    List<String>? ingredientNames,
    String? imageUrl,
    ProductSource? source,
  }) {
    return Product(
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      rawIngredientsText: rawIngredientsText ?? this.rawIngredientsText,
      ingredientNames: ingredientNames ?? this.ingredientNames,
      imageUrl: imageUrl ?? this.imageUrl,
      source: source ?? this.source,
    );
  }

  Map<String, dynamic> toJson() => {
    'barcode': barcode,
    'name': name,
    'brand': brand,
    'category': category,
    'rawIngredientsText': rawIngredientsText,
    'ingredientNames': ingredientNames,
    'imageUrl': imageUrl,
    'source': source.name,
  };

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawNames = json['ingredientNames'];
    return Product(
      barcode: json['barcode'] as String? ?? '',
      name: json['name'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      category: json['category'] as String? ?? '',
      rawIngredientsText: json['rawIngredientsText'] as String? ?? '',
      ingredientNames: rawNames is List
          ? rawNames.map((e) => e.toString()).toList()
          : <String>[],
      imageUrl: Product.sanitizeImageUrl(json['imageUrl'] as String?),
      source: ProductSource.fromKey(json['source'] as String?),
    );
  }
}
