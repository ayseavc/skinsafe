import '../../data/remote/open_beauty_facts_client.dart';
import '../../data/remote/supabase_product_data_source.dart';
import '../../data/repositories/product_repository.dart';
import '../models/product.dart';

/// Ürünün hangi katmandan çözümlendiğini belirtir.
enum ProductLookupSource { localSeed, supabaseCache, openBeautyFacts, notFound }

/// Hibrit barkod çözümleme sonucu.
class ProductLookupResult {
  const ProductLookupResult._({
    required this.barcode,
    required this.source,
    this.product,
  });

  factory ProductLookupResult.found({
    required Product product,
    required ProductLookupSource source,
  }) {
    return ProductLookupResult._(
      barcode: product.barcode,
      source: source,
      product: product,
    );
  }

  factory ProductLookupResult.notFound(String barcode) {
    return ProductLookupResult._(
      barcode: barcode,
      source: ProductLookupSource.notFound,
    );
  }

  final String barcode;
  final ProductLookupSource source;
  final Product? product;

  bool get isFound => product != null;
}

/// Sırasıyla yerel seed/önbellek -> Supabase önbelleği -> Open Beauty Facts
/// katmanlarını sorgulayan hibrit ürün arama servisi.
class HybridProductLookupService {
  const HybridProductLookupService({
    required this.localRepository,
    required this.remoteCache,
    required this.openBeautyFactsClient,
  });

  final ProductRepository localRepository;
  final RemoteProductCache remoteCache;
  final OpenBeautyFactsClient openBeautyFactsClient;

  Future<ProductLookupResult> lookupByBarcode(String barcode) async {
    final cleaned = barcode.trim();
    if (cleaned.isEmpty) {
      return ProductLookupResult.notFound(cleaned);
    }

    // 1) Yerel seed / bellek içi önbellek
    final localProduct = localRepository.findByBarcode(cleaned);
    if (localProduct != null) {
      return ProductLookupResult.found(
        product: localProduct,
        source: ProductLookupSource.localSeed,
      );
    }

    // 2) Supabase ürün önbelleği (yapılandırıldıysa)
    final remoteProduct = await remoteCache.findByBarcode(cleaned);
    if (remoteProduct != null) {
      localRepository.addOrCacheProduct(remoteProduct);
      return ProductLookupResult.found(
        product: remoteProduct,
        source: ProductLookupSource.supabaseCache,
      );
    }

    // 3) Open Beauty Facts API
    final obfProduct = await openBeautyFactsClient.fetchProductByBarcode(
      cleaned,
    );
    if (obfProduct != null) {
      localRepository.addOrCacheProduct(obfProduct);
      return ProductLookupResult.found(
        product: obfProduct,
        source: ProductLookupSource.openBeautyFacts,
      );
    }

    // 4) Bulunamadı -> Faz 2'de manuel INCI yapıştırma ekranına yönlendirir
    return ProductLookupResult.notFound(cleaned);
  }
}
