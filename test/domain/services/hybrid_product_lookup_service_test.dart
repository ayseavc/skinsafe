import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/data/remote/open_beauty_facts_client.dart';
import 'package:skinsafe/data/remote/supabase_product_data_source.dart';
import 'package:skinsafe/data/repositories/cached_product_repository.dart';
import 'package:skinsafe/data/repositories/product_repository.dart';
import 'package:skinsafe/domain/models/product.dart';
import 'package:skinsafe/domain/services/hybrid_product_lookup_service.dart';

class _FakeRemoteCache implements RemoteProductCache {
  _FakeRemoteCache(this.products, {this.onLookup});

  final Map<String, Product> products;
  final void Function(String barcode)? onLookup;

  @override
  Future<Product?> findByBarcode(String barcode) async {
    onLookup?.call(barcode);
    return products[barcode];
  }
}

void main() {
  group('HybridProductLookupService', () {
    test('returns localSeed first without calling Supabase or OBF', () async {
      var remoteCalled = false;
      var obfCalled = false;

      final service = HybridProductLookupService(
        localRepository: ProductRepository(),
        remoteCache: _FakeRemoteCache({}, onLookup: (_) => remoteCalled = true),
        openBeautyFactsClient: OpenBeautyFactsClient(
          httpClient: MockClient((_) async {
            obfCalled = true;
            return http.Response('{}', 404);
          }),
        ),
      );

      final result = await service.lookupByBarcode('8680125456769');

      expect(result.isFound, isTrue);
      expect(result.source, ProductLookupSource.localSeed);
      expect(result.product?.name, 'Hydra Boost Nemlendirici Jel');
      expect(remoteCalled, isFalse);
      expect(obfCalled, isFalse);
    });

    test('falls back to Supabase cache before Open Beauty Facts', () async {
      var obfCalled = false;
      final localRepo = ProductRepository(seedProducts: const []);
      const remoteProduct = Product(
        barcode: '5550001112223',
        name: 'Supabase Ürünü',
        brand: 'CloudBrand',
        category: 'Serum',
        rawIngredientsText: 'Aqua, Niacinamide',
        ingredientNames: ['Aqua', 'Niacinamide'],
        source: ProductSource.supabase,
      );

      final service = HybridProductLookupService(
        localRepository: localRepo,
        remoteCache: _FakeRemoteCache({'5550001112223': remoteProduct}),
        openBeautyFactsClient: OpenBeautyFactsClient(
          httpClient: MockClient((_) async {
            obfCalled = true;
            return http.Response('{}', 404);
          }),
        ),
      );

      final result = await service.lookupByBarcode('5550001112223');

      expect(result.isFound, isTrue);
      expect(result.source, ProductLookupSource.supabaseCache);
      expect(result.product?.name, 'Supabase Ürünü');
      expect(obfCalled, isFalse);
      // Yerel önbelleğe de yazılmış olmalı
      expect(localRepo.findByBarcode('5550001112223')?.name, 'Supabase Ürünü');
    });

    test(
      'falls back to Open Beauty Facts when local and Supabase miss',
      () async {
        final localRepo = ProductRepository(seedProducts: const []);
        final service = HybridProductLookupService(
          localRepository: localRepo,
          remoteCache: _FakeRemoteCache({}),
          openBeautyFactsClient: OpenBeautyFactsClient(
            httpClient: MockClient((_) async {
              return http.Response(
                jsonEncode({
                  'status': 1,
                  'product': {
                    'product_name': 'OBF Serum',
                    'brands': 'GlobalBrand',
                    'categories': 'Serum',
                    'ingredients_text': 'Aqua, Glycerin',
                  },
                }),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }),
          ),
        );

        final result = await service.lookupByBarcode('7770001112223');

        expect(result.isFound, isTrue);
        expect(result.source, ProductLookupSource.openBeautyFacts);
        expect(result.product?.name, 'OBF Serum');
        expect(localRepo.findByBarcode('7770001112223')?.name, 'OBF Serum');
      },
    );

    test('returns notFound when all lookup layers miss', () async {
      final service = HybridProductLookupService(
        localRepository: ProductRepository(seedProducts: const []),
        remoteCache: _FakeRemoteCache({}),
        openBeautyFactsClient: OpenBeautyFactsClient(
          httpClient: MockClient((_) async => http.Response('{}', 404)),
        ),
      );

      final result = await service.lookupByBarcode('9999999999999');

      expect(result.isFound, isFalse);
      expect(result.source, ProductLookupSource.notFound);
      expect(result.barcode, '9999999999999');
      expect(result.product, isNull);
    });

    test('falls back from Open Beauty Facts 404 to Open Products Facts and caches persistently', () async {
      SharedPreferences.setMockInitialValues({});
      const cachedRepo = CachedProductRepository();
      final visitedHosts = <String>[];

      final service = HybridProductLookupService(
        localRepository: ProductRepository(seedProducts: const []),
        remoteCache: _FakeRemoteCache({}),
        cachedProductRepository: cachedRepo,
        openBeautyFactsClient: OpenBeautyFactsClient(
          httpClient: MockClient((request) async {
            visitedHosts.add(request.url.host);
            if (request.url.host == 'world.openproductsfacts.org') {
              return http.Response(
                jsonEncode({
                  'status': 1,
                  'product': {
                    'product_name': 'OPF Clean Wash',
                    'brands': 'FallbackBrand',
                    'ingredients_text': 'Aqua, Glycerin',
                  },
                }),
                200,
              );
            }
            return http.Response('{}', 404);
          }),
        ),
      );

      final result = await service.lookupByBarcode('4011223344556');
      expect(visitedHosts, [
        'world.openbeautyfacts.org',
        'world.openproductsfacts.org',
      ]);
      expect(result.isFound, isTrue);
      expect(result.source, ProductLookupSource.openProductsFacts);
      expect(result.product?.source, ProductSource.openProductsFacts);

      final cached = await cachedRepo.findByBarcode('4011223344556');
      expect(cached?.name, 'OPF Clean Wash');
    });

    test(
      'falls back to Open Food Facts when Beauty and Products miss',
      () async {
        SharedPreferences.setMockInitialValues({});
        const cachedRepo = CachedProductRepository();

        final service = HybridProductLookupService(
          localRepository: ProductRepository(seedProducts: const []),
          remoteCache: _FakeRemoteCache({}),
          cachedProductRepository: cachedRepo,
          openBeautyFactsClient: OpenBeautyFactsClient(
            httpClient: MockClient((request) async {
              if (request.url.host == 'world.openfoodfacts.org') {
                return http.Response(
                  jsonEncode({
                    'status': 1,
                    'product': {
                      'product_name': 'Pure Coconut Balm',
                      'brands': 'NaturalFood',
                      'ingredients_text': 'Cocos Nucifera Oil',
                    },
                  }),
                  200,
                );
              }
              return http.Response('{}', 404);
            }),
          ),
        );

        final result = await service.lookupByBarcode('4011223344999');
        expect(result.isFound, isTrue);
        expect(result.source, ProductLookupSource.openFoodFacts);
        expect(result.product?.source, ProductSource.openFoodFacts);
      },
    );

    test('returns partial match when API has product metadata but empty ingredients_text', () async {
      SharedPreferences.setMockInitialValues({});
      final service = HybridProductLookupService(
        localRepository: ProductRepository(seedProducts: const []),
        remoteCache: _FakeRemoteCache({}),
        cachedProductRepository: const CachedProductRepository(),
        openBeautyFactsClient: OpenBeautyFactsClient(
          httpClient: MockClient((request) async {
            if (request.url.host == 'world.openbeautyfacts.org') {
              return http.Response(
                jsonEncode({
                  'status': 1,
                  'product': {
                    'product_name': 'Missing INCI Mist',
                    'brands': 'MysteryBrand',
                    'ingredients_text': '',
                  },
                }),
                200,
              );
            }
            return http.Response('{}', 404);
          }),
        ),
      );

      final result = await service.lookupByBarcode('4022334455667');
      expect(result.isPartial, isTrue);
      expect(result.isFound, isFalse);
      expect(result.product?.name, 'Missing INCI Mist');
      expect(result.product?.brand, 'MysteryBrand');
    });

    test('matches UPC-A 12-digit lookup against 0-prefixed EAN-13 in persistent cache', () async {
      SharedPreferences.setMockInitialValues({});
      const cachedRepo = CachedProductRepository();
      await cachedRepo.saveProduct(
        const Product(
          barcode: '0036000291452',
          name: 'UPC Normalized Lotion',
          brand: 'GlobalCare',
          category: 'Nemlendirici',
          rawIngredientsText: 'Aqua, Glycerin',
          ingredientNames: ['Aqua', 'Glycerin'],
          source: ProductSource.manual,
        ),
      );

      var networkCalled = false;
      final service = HybridProductLookupService(
        localRepository: ProductRepository(seedProducts: const []),
        remoteCache: _FakeRemoteCache({}),
        cachedProductRepository: cachedRepo,
        openBeautyFactsClient: OpenBeautyFactsClient(
          httpClient: MockClient((_) async {
            networkCalled = true;
            return http.Response('{}', 404);
          }),
        ),
      );

      final result = await service.lookupByBarcode('036000291452');
      expect(result.isFound, isTrue);
      expect(result.source, ProductLookupSource.localCache);
      expect(result.product?.name, 'UPC Normalized Lotion');
      expect(networkCalled, isFalse);
    });
  });
}
