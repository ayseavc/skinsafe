import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skinsafe/data/remote/open_beauty_facts_client.dart';
import 'package:skinsafe/domain/models/product.dart';

void main() {
  group('OpenBeautyFactsClient', () {
    test(
      'parses valid product response and sends SkinSafe User-Agent',
      () async {
        String? capturedUserAgent;
        Uri? capturedUri;

        final mockClient = MockClient((request) async {
          capturedUserAgent = request.headers['User-Agent'];
          capturedUri = request.url;
          return http.Response(
            jsonEncode({
              'status': 1,
              'product': {
                'product_name': 'Hydrating Cream',
                'brands': 'DemoBrand, Secondary',
                'categories': 'Nemlendiriciler, Yüz Bakımı',
                'image_front_url': 'https://images.example.com/cream.jpg',
                'ingredients_text': 'Aqua, Glycerin, Niacinamide',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final client = OpenBeautyFactsClient(httpClient: mockClient);
        final product = await client.fetchProductByBarcode('1234567890123');

        expect(capturedUserAgent, 'SkinSafe/1.0 (Flutter)');
        expect(
          capturedUri.toString(),
          'https://world.openbeautyfacts.org/api/v2/product/1234567890123.json',
        );
        expect(product, isNotNull);
        expect(product!.name, 'Hydrating Cream');
        expect(product.brand, 'DemoBrand');
        expect(product.category, 'Nemlendiriciler');
        expect(product.imageUrl, 'https://images.example.com/cream.jpg');
        expect(product.source, ProductSource.openBeautyFacts);
        expect(product.ingredientNames, ['Aqua', 'Glycerin', 'Niacinamide']);
      },
    );

    test('falls back to ingredients_text_en and ingredients_text_tr', () async {
      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'status': 1,
            'product': {
              'product_name_tr': 'Yatıştırıcı Jel',
              'brands': 'TestMarka',
              'ingredients_text': '',
              'ingredients_text_en': 'Aqua, Panthenol',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final client = OpenBeautyFactsClient(httpClient: mockClient);
      final product = await client.fetchProductByBarcode('9998887776665');

      expect(product, isNotNull);
      expect(product!.name, 'Yatıştırıcı Jel');
      expect(product.ingredientNames, ['Aqua', 'Panthenol']);
    });

    test('returns null on 404 response', () async {
      final mockClient = MockClient(
        (_) async => http.Response('Not found', 404),
      );
      final client = OpenBeautyFactsClient(httpClient: mockClient);

      expect(await client.fetchProductByBarcode('0000000000000'), isNull);
    });

    test('returns null when status is 0 or product name is missing', () async {
      final statusZeroClient = MockClient(
        (_) async => http.Response(jsonEncode({'status': 0}), 200),
      );
      expect(
        await OpenBeautyFactsClient(httpClient: statusZeroClient)
            .fetchProductByBarcode('111'),
        isNull,
      );

      final missingNameClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'status': 1,
            'product': {'brands': 'OnlyBrand'},
          }),
          200,
        ),
      );
      expect(
        await OpenBeautyFactsClient(httpClient: missingNameClient)
            .fetchProductByBarcode('222'),
        isNull,
      );
    });

    test(
      'returns null on timeout and malformed JSON without throwing',
      () async {
        final timeoutClient = MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return http.Response('{}', 200);
        });
        final timedOut = await OpenBeautyFactsClient(
          httpClient: timeoutClient,
          timeout: const Duration(milliseconds: 10),
        ).fetchProductByBarcode('333');
        expect(timedOut, isNull);

        final badJsonClient = MockClient(
          (_) async => http.Response('not-valid-json', 200),
        );
        final badJson = await OpenBeautyFactsClient(httpClient: badJsonClient)
            .fetchProductByBarcode('444');
        expect(badJson, isNull);
      },
    );

    test('rejects non-https and malformed image URLs and prefers valid https fallback', () async {
      for (final unsafeUrl in [
        'http://images.example.com/insecure.jpg',
        'javascript:alert(1)',
        'data:image/png;base64,abc',
        'not-a-valid-url',
        'https://',
      ]) {
        final client = OpenBeautyFactsClient(
          httpClient: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'status': 1,
                'product': {
                  'product_name': 'URL Safety Cream',
                  'image_front_url': unsafeUrl,
                  'ingredients_text': 'Aqua',
                },
              }),
              200,
            );
          }),
        );
        final product = await client.fetchProductByBarcode('555');
        expect(product, isNotNull);
        expect(product!.imageUrl, isNull, reason: 'Failed for $unsafeUrl');
      }

      final fallbackClient = OpenBeautyFactsClient(
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'status': 1,
              'product': {
                'product_name': 'Fallback Cream',
                'image_front_url': 'http://insecure.example.com/a.jpg',
                'image_url': 'https://secure.example.com/b.jpg',
                'ingredients_text': 'Aqua',
              },
            }),
            200,
          );
        }),
      );
      final fallbackProduct = await fallbackClient.fetchProductByBarcode('556');
      expect(fallbackProduct!.imageUrl, 'https://secure.example.com/b.jpg');
      expect(Product.sanitizeImageUrl('http://evil.example.com/x.png'), isNull);
    });
  });
}
