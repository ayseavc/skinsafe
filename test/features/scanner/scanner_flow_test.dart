import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/app/app_shell.dart';
import 'package:skinsafe/app/skinsafe_app.dart';
import 'package:skinsafe/core/theme/app_theme.dart';
import 'package:skinsafe/data/remote/open_beauty_facts_client.dart';
import 'package:skinsafe/data/remote/supabase_product_data_source.dart';
import 'package:skinsafe/data/repositories/cached_product_repository.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/data/repositories/repository_providers.dart';
import 'package:skinsafe/data/repositories/scan_history_repository.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/features/scanner/application/ingredient_ocr_service.dart';
import 'package:skinsafe/features/scanner/presentation/manual_inci_screen.dart';
import 'package:skinsafe/features/scanner/presentation/scanner_screen.dart';
import 'package:skinsafe/features/scanner/presentation/widgets/camera_scanner_viewport.dart';

class _FakeOcrService implements IngredientOcrService {
  _FakeOcrService(this.result);

  final OcrReadResult result;
  OcrImageSource? lastSource;

  @override
  Future<OcrReadResult> scanIngredients(OcrImageSource source) async {
    lastSource = source;
    return result;
  }
}

class _EmptyRemoteCache implements RemoteProductCache {
  @override
  Future<Product?> findByBarcode(String barcode) async => null;
}

class _ThrowingRemoteCache implements RemoteProductCache {
  @override
  Future<Product?> findByBarcode(String barcode) async {
    throw Exception('Network unavailable');
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      ProfileRepository.storageKey: jsonEncode(
        const UserSkinProfile(
          displayName: 'Test',
          skinType: SkinType.sensitive,
          sensitivityLevel: SensitivityLevel.high,
          allergens: ['parfüm'],
          onboardingCompleted: true,
        ).toJson(),
      ),
    });
  });

  Widget buildScannerApp({
    required OpenBeautyFactsClient obfClient,
    RemoteProductCache? remoteCache,
    ValueChanged<ValueChanged<String>>? onCameraMounted,
    ValueChanged<bool>? onActiveChanged,
    Widget? cameraOverride,
  }) {
    return ProviderScope(
      overrides: [
        navigationTabProvider.overrideWith(_FixedScannerTabNotifier.new),
        remoteProductCacheProvider.overrideWithValue(
          remoteCache ?? _EmptyRemoteCache(),
        ),
        openBeautyFactsClientProvider.overrideWithValue(obfClient),
        scannerCameraBuilderProvider.overrideWithValue((
          context,
          onBarcodeDetected,
          torchEnabled,
          active,
        ) {
          onCameraMounted?.call(onBarcodeDetected);
          onActiveChanged?.call(active);
          return cameraOverride ??
              const Center(child: Text('Sahte Kamera Önizleme'));
        }),
      ],
      child: MaterialApp(
        theme: SkinSafeTheme.lightTheme,
        home: const ScannerScreen(),
      ),
    );
  }

  group('ScannerScreen & ManualInciScreen flows', () {
    testWidgets(
      'looks up non-seed barcode via mock Open Beauty Facts and records history',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        ValueChanged<String>? triggerScan;
        final mockObf = OpenBeautyFactsClient(
          httpClient: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'status': 1,
                'product': {
                  'product_name': 'External Mist Spray',
                  'brands': 'GlobalSkin',
                  'categories': 'Tonik',
                  'ingredients_text':
                      'Aqua, Glycerin, Parfum, Xylitylglucoside',
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );

        await tester.pumpWidget(
          buildScannerApp(
            obfClient: mockObf,
            onCameraMounted: (cb) => triggerScan = cb,
          ),
        );
        await tester.pumpAndSettle();

        triggerScan!('4000111222333');
        await tester.pumpAndSettle();

        expect(find.text('Ürün Analizi'), findsOneWidget);
        expect(find.text('Open Beauty Facts'), findsOneWidget);
        expect(find.text('External Mist Spray'), findsOneWidget);
        expect(find.text('Alerji Profiline Göre Uyarılar'), findsOneWidget);
        expect(find.text('Bilinmeyen: 1'), findsOneWidget);

        const historyRepo = ScanHistoryRepository();
        final entries = await historyRepo.getAll();
        expect(entries.length, 1);
        expect(entries.first.barcode, '4000111222333');
      },
    );

    testWidgets(
      'falls back to ManualInciScreen on notFound and completes manual analysis',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        ValueChanged<String>? triggerScan;
        final mockObf = OpenBeautyFactsClient(
          httpClient: MockClient((_) async => http.Response('{}', 404)),
        );

        await tester.pumpWidget(
          buildScannerApp(
            obfClient: mockObf,
            onCameraMounted: (cb) => triggerScan = cb,
          ),
        );
        await tester.pumpAndSettle();

        triggerScan!('9998887770001');
        await tester.pumpAndSettle();

        // Manuel INCI ekranı barkod dolu olarak açılmalı
        expect(find.text('Manuel İçerik Analizi'), findsOneWidget);
        expect(find.text('9998887770001'), findsOneWidget);

        await tester.enterText(find.byType(TextField).at(0), 'El Kremi Manuel');
        await tester.enterText(
          find.byType(TextField).last,
          'İçindekiler: Aqua, Parfum (Fragrance), Proprietary Complex Z',
        );
        await tester.scrollUntilVisible(
          find.text('İçeriği Analiz Et'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('İçeriği Analiz Et'));
        await tester.pumpAndSettle();

        expect(find.text('Ürün Analizi'), findsOneWidget);
        expect(find.text('Manuel Analiz'), findsOneWidget);
        expect(find.text('El Kremi Manuel'), findsOneWidget);
        expect(find.text('Alerji Profiline Göre Uyarılar'), findsOneWidget);
        expect(find.text('Bilinmeyen: 1'), findsOneWidget);

        const historyRepo = ScanHistoryRepository();
        final entries = await historyRepo.getAll();
        expect(entries.length, 1);
        expect(entries.first.productName, 'El Kremi Manuel');
      },
    );

    testWidgets(
      'handles invalid barcode, camera permission fallback, and network error gracefully',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildScannerApp(
            obfClient: OpenBeautyFactsClient(
              httpClient: MockClient((_) async => http.Response('{}', 404)),
            ),
            remoteCache: _ThrowingRemoteCache(),
            cameraOverride: const Center(child: Text('Kamera izni verilmedi.')),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kamera izni verilmedi.'), findsOneWidget);

        // Boş barkod uyarısı
        await tester.tap(find.text('Sorgula'));
        await tester.pumpAndSettle();
        expect(
          find.text('Lütfen geçerli bir barkod numarası gir.'),
          findsOneWidget,
        );

        // Ağ hatası durumunda çökmeden uyarı göster
        await tester.enterText(find.byType(TextField).first, '4000999888777');
        await tester.tap(find.text('Sorgula'));
        await tester.pumpAndSettle();
        expect(find.textContaining('bağlantı hatası oluştu'), findsOneWidget);
      },
    );

    testWidgets(
      'debounces rapid duplicate barcode detections to a single lookup',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        var obfCalls = 0;
        ValueChanged<String>? triggerScan;
        final mockObf = OpenBeautyFactsClient(
          httpClient: MockClient((_) async {
            obfCalls++;
            return http.Response(
              jsonEncode({
                'status': 1,
                'product': {
                  'product_name': 'Debounce Serum',
                  'brands': 'TestLab',
                  'ingredients_text': 'Aqua, Glycerin',
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );

        await tester.pumpWidget(
          buildScannerApp(
            obfClient: mockObf,
            onCameraMounted: (cb) => triggerScan = cb,
          ),
        );
        await tester.pumpAndSettle();

        triggerScan!('5556667778889');
        triggerScan!('5556667778889');
        triggerScan!('5556667778889');
        await tester.pumpAndSettle();

        expect(obfCalls, 1);
        expect(find.text('Debounce Serum'), findsOneWidget);
      },
    );

    testWidgets('quick demo barcode chip opens ProductAnalysisScreen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildScannerApp(
          obfClient: OpenBeautyFactsClient(
            httpClient: MockClient((_) async => http.Response('{}', 404)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hydra Boost'));
      await tester.pumpAndSettle();

      expect(find.text('Ürün Analizi'), findsOneWidget);
      expect(find.text('Hydra Boost Nemlendirici Jel'), findsOneWidget);
    });

    testWidgets(
      'locks camera route while analysis screen is open and resumes after back navigation',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        var obfCalls = 0;
        bool? lastActiveState;
        ValueChanged<String>? triggerScan;
        final mockObf = OpenBeautyFactsClient(
          httpClient: MockClient((request) async {
            obfCalls++;
            final isSecond = request.url.path.contains('7770001112223');
            return http.Response(
              jsonEncode({
                'status': 1,
                'product': {
                  'product_name': isSecond ? 'Second Serum' : 'First Serum',
                  'brands': 'LockTestLab',
                  'ingredients_text': 'Aqua, Glycerin',
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );

        await tester.pumpWidget(
          buildScannerApp(
            obfClient: mockObf,
            onCameraMounted: (cb) => triggerScan = cb,
            onActiveChanged: (active) => lastActiveState = active,
          ),
        );
        await tester.pumpAndSettle();
        expect(lastActiveState, isTrue);

        // İlk barkod -> analiz ekranı açılır ve kamera kilitlenir.
        triggerScan!('6660001112223');
        await tester.pumpAndSettle();
        expect(obfCalls, 1);
        expect(lastActiveState, isFalse);
        expect(find.text('First Serum'), findsOneWidget);

        // Analiz ekranı açıkken 2.5 sn üstü sonra aynı ve farklı barkod tetiklenirse yoksayılmalı.
        await tester.pump(const Duration(seconds: 3));
        triggerScan!('6660001112223');
        triggerScan!('7770001112223');
        await tester.pumpAndSettle();
        expect(obfCalls, 1);
        expect(find.text('First Serum'), findsOneWidget);
        expect(find.text('Second Serum'), findsNothing);

        // Geri dönüldüğünde tarama tekrar aktifleşmeli.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(lastActiveState, isTrue);

        // Yeni barkod taraması çalışmalı ve ikinci analiz ekranını açmalı.
        triggerScan!('7770001112223');
        await tester.pumpAndSettle();
        expect(obfCalls, 2);
        expect(find.text('Second Serum'), findsOneWidget);
      },
    );

    testWidgets(
      'shows clear Turkish message on unsupported QR without swallowing silently',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        ValueChanged<String>? triggerScan;
        await tester.pumpWidget(
          buildScannerApp(
            obfClient: OpenBeautyFactsClient(
              httpClient: MockClient((_) async => http.Response('{}', 404)),
            ),
            onCameraMounted: (cb) => triggerScan = cb,
          ),
        );
        await tester.pumpAndSettle();

        triggerScan!('https://example.com/campaign');
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Bu bir ürün barkodu değil'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'redirects partial API response (empty ingredients) to pre-filled ManualInciScreen',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        ValueChanged<String>? triggerScan;
        final mockObf = OpenBeautyFactsClient(
          httpClient: MockClient((request) async {
            if (request.url.host == 'world.openbeautyfacts.org') {
              return http.Response(
                jsonEncode({
                  'status': 1,
                  'product': {
                    'product_name': 'Kısmi API Kremi',
                    'brands': 'PartialBrand',
                    'ingredients_text': '',
                  },
                }),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }
            return http.Response('{}', 404);
          }),
        );

        await tester.pumpWidget(
          buildScannerApp(
            obfClient: mockObf,
            onCameraMounted: (cb) => triggerScan = cb,
          ),
        );
        await tester.pumpAndSettle();

        triggerScan!('4008889990001');
        await tester.pumpAndSettle();

        expect(find.text('Manuel İçerik Analizi'), findsOneWidget);
        expect(find.textContaining('içerik listesi eksik'), findsOneWidget);
        expect(find.text('Kısmi API Kremi'), findsOneWidget);
        expect(find.text('PartialBrand'), findsOneWidget);
        expect(find.text('4008889990001'), findsOneWidget);
      },
    );

    testWidgets(
      'reopens barcode-less manual scan from HomeScreen history and serves barcoded manual scan offline',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        ValueChanged<String>? triggerScan;
        var networkShouldThrow = false;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              remoteProductCacheProvider.overrideWithValue(_EmptyRemoteCache()),
              openBeautyFactsClientProvider.overrideWithValue(
                OpenBeautyFactsClient(
                  httpClient: MockClient((_) async {
                    if (networkShouldThrow) {
                      throw Exception('Offline');
                    }
                    return http.Response('{}', 404);
                  }),
                ),
              ),
              scannerCameraBuilderProvider.overrideWithValue((
                context,
                onBarcodeDetected,
                torchEnabled,
                active,
              ) {
                triggerScan = onBarcodeDetected;
                return const Center(child: Text('Sahte Kamera Önizleme'));
              }),
            ],
            child: const SkinSafeApp(),
          ),
        );
        await tester.pumpAndSettle();

        // 1) Tara sekmesinden barkodsuz manuel analiz kaydet
        await tester.tap(find.text('Barkod Tara'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Fotoğraftan OCR / Manuel INCI Analizi'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Fotoğraftan OCR / Manuel INCI Analizi'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField).at(0),
          'Barkodsuz Test Serumu',
        );
        await tester.enterText(find.byType(TextField).last, 'Aqua, Glycerin');
        await tester.scrollUntilVisible(
          find.text('İçeriği Analiz Et'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('İçeriği Analiz Et'));
        await tester.pumpAndSettle();
        expect(find.text('Barkodsuz Test Serumu'), findsOneWidget);

        // Ana Sayfa'ya dön ve son taramadan tekrar aç
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ana Sayfa').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Barkodsuz Test Serumu'));
        await tester.pumpAndSettle();
        expect(find.text('Ürün Analizi'), findsOneWidget);
        expect(find.text('Barkodsuz Test Serumu'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 2) Barkodlu manuel analiz kaydet -> ağ hata veriyorken tekrar tarat -> önbellekten açılmalı
        await tester.tap(find.text('Tara').last);
        await tester.pumpAndSettle();
        triggerScan!('4007776665554');
        await tester.pumpAndSettle();
        expect(find.text('Manuel İçerik Analizi'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).at(0),
          'Offline Önbellek Kremi',
        );
        await tester.enterText(find.byType(TextField).last, 'Aqua, Glycerin');
        await tester.scrollUntilVisible(
          find.text('İçeriği Analiz Et'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('İçeriği Analiz Et'));
        await tester.pumpAndSettle();
        expect(find.text('Offline Önbellek Kremi'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        networkShouldThrow = true;

        triggerScan!('4007776665554');
        await tester.pumpAndSettle();
        expect(find.text('Ürün Analizi'), findsOneWidget);
        expect(find.text('Offline Önbellek Kremi'), findsOneWidget);
      },
    );

    testWidgets(
      'reads ingredients via mock OCR camera, allows editing, analyzes, and caches result',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fakeOcr = _FakeOcrService(
          const OcrReadResult(
            status: OcrReadStatus.success,
            extractedText: 'Aqua, Glycerin, Niacinamide',
            message: 'Metin fotoğraftan okundu.',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ingredientOcrServiceProvider.overrideWithValue(fakeOcr),
            ],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const ManualInciScreen(initialBarcode: '8680999111222'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('İçindekiler Fotoğrafı Çek (OCR)'));
        await tester.pumpAndSettle();

        expect(fakeOcr.lastSource, OcrImageSource.camera);
        expect(find.text('Metin fotoğraftan okundu.'), findsOneWidget);
        expect(find.text('Aqua, Glycerin, Niacinamide'), findsOneWidget);

        await tester.enterText(find.byType(TextField).at(0), 'OCR Test Serumu');
        await tester.enterText(
          find.byType(TextField).last,
          'Aqua, Glycerin, Niacinamide, Xanthan Gum',
        );
        await tester.scrollUntilVisible(
          find.text('İçeriği Analiz Et'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('İçeriği Analiz Et'));
        await tester.pumpAndSettle();

        expect(find.text('Ürün Analizi'), findsOneWidget);
        expect(find.text('OCR Test Serumu'), findsOneWidget);

        const cacheRepo = CachedProductRepository();
        final cached = await cacheRepo.findByBarcode('8680999111222');
        expect(cached?.name, 'OCR Test Serumu');
      },
    );

    testWidgets(
      'handles OCR gallery, cancelled, and web-unsupported states gracefully',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final webStubOcr = _FakeOcrService(
          const OcrReadResult(
            status: OcrReadStatus.unsupportedPlatform,
            message:
                'Fotoğraftan otomatik okuma Android/iOS uygulamasında çalışır; '
                'içerik metnini aşağıya yapıştırabilirsiniz.',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ingredientOcrServiceProvider.overrideWithValue(webStubOcr),
            ],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const ManualInciScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Galeriden Seç'));
        await tester.pumpAndSettle();

        expect(webStubOcr.lastSource, OcrImageSource.gallery);
        expect(
          find.textContaining('Android/iOS uygulamasında çalışır'),
          findsOneWidget,
        );
      },
    );
  });
}

class _FixedScannerTabNotifier extends NavigationTabNotifier {
  @override
  int build() => 1;
}
