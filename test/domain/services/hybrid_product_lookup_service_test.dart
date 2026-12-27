import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skinsafe/data/remote/open_beauty_facts_client.dart';
import 'package:skinsafe/data/remote/supabase_product_data_source.dart';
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
  });
}
