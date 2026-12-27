import '../../domain/models/analysis_result.dart';
import '../../domain/models/ingredient.dart';
import '../../domain/models/product.dart';
import '../../domain/models/user_skin_profile.dart';
import '../../domain/services/inci_parser.dart';
import '../../domain/services/skin_analysis_engine.dart';
import '../seed/products_seed.dart';

/// Ürün kataloğu ve öneri repository'si.
class ProductRepository {
  ProductRepository({List<Product>? seedProducts, InciParser? parser})
    : _parser = parser ?? const InciParser(),
      _products = List<Product>.from(seedProducts ?? kSeedProducts);

  final InciParser _parser;
  final List<Product> _products;

  List<Product> getAll() => List<Product>.unmodifiable(_products);

  Product? findByBarcode(String barcode) {
    final cleaned = barcode.trim();
    if (cleaned.isEmpty) return null;
    for (final product in _products) {
      if (product.barcode == cleaned) return product;
    }
    return null;
  }

  void addOrCacheProduct(Product product) {
    final index = _products.indexWhere((p) => p.barcode == product.barcode);
    if (index >= 0) {
      _products[index] = product;
    } else {
      _products.insert(0, product);
    }
  }

  List<String> getCategories() {
    final categories = <String>{for (final p in _products) p.category}.toList()
      ..sort();
    return categories;
  }

  List<Product> search(String query, {String? category}) {
    final norm = _parser.normalize(query);
    return _products.where((product) {
      if (category != null &&
          category.isNotEmpty &&
          product.category != category) {
        return false;
      }
      if (norm.isEmpty) return true;
      return _parser.normalize(product.name).contains(norm) ||
          _parser.normalize(product.brand).contains(norm) ||
          _parser.normalize(product.category).contains(norm) ||
          product.barcode.contains(norm);
    }).toList();
  }

  /// Kullanıcı profiline göre en yüksek uyumluluk puanına sahip ürünleri döner.
  List<AnalysisResult> getRecommendations({
    required UserSkinProfile profile,
    required List<Ingredient> dictionary,
    required SkinAnalysisEngine engine,
    String? category,
    int limit = 10,
  }) {
    final filtered = category == null || category.isEmpty
        ? _products
        : _products.where((p) => p.category == category).toList();

    final analyzed =
        filtered
            .map(
              (product) => engine.analyze(
                product: product,
                profile: profile,
                dictionary: dictionary,
              ),
            )
            .toList()
          ..sort((a, b) {
            final byScore = b.compatibilityScore.compareTo(
              a.compatibilityScore,
            );
            if (byScore != 0) return byScore;
            return a.product.name.compareTo(b.product.name);
          });

    if (analyzed.length <= limit) return analyzed;
    return analyzed.sublist(0, limit);
  }
}
