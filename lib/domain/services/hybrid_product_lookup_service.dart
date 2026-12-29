import '../../data/remote/open_beauty_facts_client.dart';
import '../../data/remote/supabase_product_data_source.dart';
import '../../data/repositories/cached_product_repository.dart';
import '../../data/repositories/product_repository.dart';
import '../models/product.dart';
import 'barcode_payload_parser.dart';

/// Ürünün hangi katmandan çözümlendiğini belirtir.
enum ProductLookupSource {
  localCache,
  localSeed,
  supabaseCache,
  openBeautyFacts,
  openProductsFacts,
  openFoodFacts,
  notFound,
}

/// Hibrit barkod çözümleme sonucu.
class ProductLookupResult {
  const ProductLookupResult._({
    required this.barcode,
    required this.source,
    this.product,
    this.isPartial = false,
  });

  factory ProductLookupResult.found({
    required Product product,
    required ProductLookupSource source,
  }) {
    return ProductLookupResult._(
      barcode: product.barcode,
      source: source,
      product: product,
      isPartial: false,
    );
  }

  factory ProductLookupResult.partial({
    required String barcode,
    required Product product,
    required ProductLookupSource source,
  }) {
    return ProductLookupResult._(
      barcode: barcode,
      source: source,
      product: product,
      isPartial: true,
    );
  }

  factory ProductLookupResult.notFound(String barcode) {
    return ProductLookupResult._(
      barcode: barcode,
      source: ProductLookupSource.notFound,
      isPartial: false,
    );
  }

  final String barcode;
  final ProductLookupSource source;
  final Product? product;
  final bool isPartial;

  bool get isFound => product != null && !isPartial;
}

/// Sırasıyla öğrenen yerel önbellek -> yerel seed/bellek -> Supabase ->
/// Open Beauty Facts -> Open Products Facts -> Open Food Facts katmanlarını
/// sorgulayan hibrit ürün arama servisi.
class HybridProductLookupService {
  const HybridProductLookupService({
    required this.localRepository,
    required this.remoteCache,
    required this.openBeautyFactsClient,
    this.cachedProductRepository,
  });

  final ProductRepository localRepository;
  final RemoteProductCache remoteCache;
  final OpenBeautyFactsClient openBeautyFactsClient;
  final ProductCacheStore? cachedProductRepository;

  Future<ProductLookupResult> lookupByBarcode(String rawBarcode) async {
    final parsed = BarcodePayloadParser.parse(rawBarcode);
    final primaryBarcode = parsed.isUsable
        ? parsed.primaryBarcode!
        : rawBarcode.trim();
    if (primaryBarcode.isEmpty) {
      return ProductLookupResult.notFound('');
    }

    final candidates = parsed.isUsable
        ? parsed.lookupCandidates
        : BarcodePayloadParser.buildLookupCandidates(primaryBarcode);

    Product? bestPartial;
    ProductLookupSource? bestPartialSource;

    void recordPartial(Product product, ProductLookupSource source) {
      if (bestPartial == null) {
        bestPartial = product;
        bestPartialSource = source;
      }
    }

    // 1) Öğrenen kalıcı yerel önbellek
    final cachedProduct = await cachedProductRepository?.findByAnyCandidate(
      candidates,
    );
    if (cachedProduct != null) {
      if (cachedProduct.hasIngredients) {
        return ProductLookupResult.found(
          product: cachedProduct,
          source: ProductLookupSource.localCache,
        );
      }
      recordPartial(cachedProduct, ProductLookupSource.localCache);
    }

    // 2) Yerel seed / bellek içi önbellek
    for (final candidate in candidates) {
      final localProduct = localRepository.findByBarcode(candidate);
      if (localProduct != null) {
        if (localProduct.hasIngredients) {
          return ProductLookupResult.found(
            product: localProduct,
            source: ProductLookupSource.localSeed,
          );
        }
        recordPartial(localProduct, ProductLookupSource.localSeed);
      }
    }

    // 3) Supabase ürün önbelleği (yapılandırıldıysa)
    for (final candidate in candidates) {
      final remoteProduct = await remoteCache.findByBarcode(candidate);
      if (remoteProduct != null) {
        if (remoteProduct.hasIngredients) {
          localRepository.addOrCacheProduct(remoteProduct);
          await cachedProductRepository?.saveProduct(remoteProduct);
          return ProductLookupResult.found(
            product: remoteProduct,
            source: ProductLookupSource.supabaseCache,
          );
        }
        recordPartial(remoteProduct, ProductLookupSource.supabaseCache);
      }
    }

    // 4) Çoklu Open Facts API yedekleme zinciri
    const tiers = [
      (
        baseUrl: OpenBeautyFactsClient.openBeautyFactsBaseUrl,
        productSource: ProductSource.openBeautyFacts,
        lookupSource: ProductLookupSource.openBeautyFacts,
      ),
      (
        baseUrl: OpenBeautyFactsClient.openProductsFactsBaseUrl,
        productSource: ProductSource.openProductsFacts,
        lookupSource: ProductLookupSource.openProductsFacts,
      ),
      (
        baseUrl: OpenBeautyFactsClient.openFoodFactsBaseUrl,
        productSource: ProductSource.openFoodFacts,
        lookupSource: ProductLookupSource.openFoodFacts,
      ),
    ];

    for (final tier in tiers) {
      for (final candidate in candidates) {
        final apiProduct = await openBeautyFactsClient.fetchProductByBarcode(
          candidate,
          baseUrlOverride: tier.baseUrl,
          source: tier.productSource,
        );
        if (apiProduct == null) continue;
        if (apiProduct.hasIngredients) {
          localRepository.addOrCacheProduct(apiProduct);
          await cachedProductRepository?.saveProduct(apiProduct);
          return ProductLookupResult.found(
            product: apiProduct,
            source: tier.lookupSource,
          );
        }
        recordPartial(apiProduct, tier.lookupSource);
      }
    }

    // 5) Ürün adı/markası bulundu ama içerik metni eksikse kısmi eşleşme dön
    if (bestPartial != null && bestPartialSource != null) {
      return ProductLookupResult.partial(
        barcode: primaryBarcode,
        product: bestPartial!,
        source: bestPartialSource!,
      );
    }

    // 6) Hiçbir katmanda bulunamadı
    return ProductLookupResult.notFound(primaryBarcode);
  }
}
