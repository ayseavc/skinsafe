import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/app/skinsafe_app.dart';
import 'package:skinsafe/core/providers/clock_provider.dart';
import 'package:skinsafe/data/remote/open_beauty_facts_client.dart';
import 'package:skinsafe/data/remote/supabase_product_data_source.dart';
import 'package:skinsafe/data/repositories/product_repository.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/data/repositories/repository_providers.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/features/scanner/presentation/widgets/camera_scanner_viewport.dart';

class _EmptyRemoteCache implements RemoteProductCache {
  @override
  Future<Product?> findByBarcode(String barcode) async => null;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('End-to-end SkinSafe user journeys', () {
    testWidgets(
      'onboarding -> non-seed barcode -> manual INCI -> analysis -> SKT calendar & live detail',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fixedNow = DateTime(2026, 5, 1, 10, 0, 0);
        ValueChanged<String>? triggerScan;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clockProvider.overrideWithValue(() => fixedNow),
              remoteProductCacheProvider.overrideWithValue(_EmptyRemoteCache()),
              openBeautyFactsClientProvider.overrideWithValue(
                OpenBeautyFactsClient(
                  httpClient: MockClient((_) async => http.Response('{}', 404)),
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

        // 1) Onboarding ile özel profil oluştur: Hassas + Yüksek + Parfüm alerjisi
        expect(find.text('SkinSafe’e Hoş Geldin'), findsOneWidget);
        await tester.tap(find.text('Profili Oluşturmaya Başla'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Aylin');
        await tester.ensureVisible(find.text('Hassas'));
        await tester.tap(find.text('Hassas'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Devam Et'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Yüksek'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Devam Et'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Parfüm'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kurulumu Tamamla'));
        await tester.pumpAndSettle();

        // Ana Sayfa'da profil rozetleri yansımalı
        expect(find.text('Merhaba, Aylin'), findsOneWidget);
        expect(find.text('Cilt Tipi: Hassas'), findsOneWidget);
        expect(find.text('Hassasiyet: Yüksek'), findsOneWidget);
        expect(find.text('1 alerjen'), findsOneWidget);

        // 2) Tarayıcıya geç ve seed dışı barkod tetikle -> Manuel INCI ekranı
        await tester.tap(find.text('Barkod Tara'));
        await tester.pumpAndSettle();
        expect(triggerScan, isNotNull);

        triggerScan!('9988776655443');
        await tester.pumpAndSettle();

        expect(find.text('Manuel İçerik Analizi'), findsOneWidget);
        expect(find.text('9988776655443'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).at(0),
          'Sentetik Parfümlü Test Losyonu',
        );
        await tester.enterText(
          find.byType(TextField).last,
          'İçindekiler: Aqua, Glycerin, Parfum, MysteryCompound99',
        );
        await tester.scrollUntilVisible(
          find.text('İçeriği Analiz Et'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(find.text('İçeriği Analiz Et'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('İçeriği Analiz Et'));
        await tester.pumpAndSettle();

        // 3) ProductAnalysisScreen: Manuel Analiz, alerji uyarısı ve bilinmeyen içerik
        expect(find.text('Ürün Analizi'), findsOneWidget);
        expect(find.text('Manuel Analiz'), findsOneWidget);
        expect(find.text('Sentetik Parfümlü Test Losyonu'), findsOneWidget);
        expect(find.text('Alerji Profiline Göre Uyarılar'), findsOneWidget);
        expect(find.text('Bilinmeyen: 1'), findsOneWidget);

        // 4) Ürünlerime Ekle -> 6 Ay PAO -> Takvime Kaydet
        await tester.scrollUntilVisible(
          find.text('Ürünlerime Ekle'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(find.text('Ürünlerime Ekle'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ürünlerime Ekle'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('6 Ay'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Takvime Kaydet'));
        await tester.pumpAndSettle();
        expect(find.text('Ürün takvimine eklendi.'), findsOneWidget);

        // ProductAnalysisScreen'den AppShell'e dön (ManualInciScreen pushReplacement kullandı)
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 5) Takvim sekmesinde ürün ve canlı geri sayım detayı görünmeli
        await tester.tap(find.text('Takvim'));
        await tester.pumpAndSettle();
        expect(find.text('Sentetik Parfümlü Test Losyonu'), findsOneWidget);

        await tester.tap(find.text('Sentetik Parfümlü Test Losyonu'));
        await tester.pumpAndSettle();
        expect(find.text('SKT Detayı'), findsOneWidget);
        expect(find.text('6 Ay'), findsOneWidget);
        expect(find.byKey(const Key('countdown_days')), findsOneWidget);
        expect(find.byKey(const Key('countdown_seconds')), findsOneWidget);

        // Detay ekranını kapat; açık Timer kalırsa test fail eder
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Ürün Takvimi'), findsOneWidget);
      },
    );

    testWidgets(
      'profile update propagates live to Home, Dictionary allergen badge, and Recommendations',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({
          ProfileRepository.storageKey: jsonEncode(
            const UserSkinProfile(
              displayName: 'Ekin',
              skinType: SkinType.dry,
              sensitivityLevel: SensitivityLevel.low,
              allergens: [],
              onboardingCompleted: true,
            ).toJson(),
          ),
        });

        final syntheticRepo = ProductRepository(
          seedProducts: const [
            Product(
              barcode: '2000000000001',
              name: 'Sade Bariyer Serumu',
              brand: 'CalmLab',
              category: 'Serum',
              rawIngredientsText: 'Aqua, Glycerin, Niacinamide',
              ingredientNames: [],
            ),
            Product(
              barcode: '2000000000002',
              name: 'Parfümlü Zengin Krem',
              brand: 'RichLab',
              category: 'Nemlendirici',
              rawIngredientsText: 'Aqua, Butyrospermum Parkii Butter, Parfum',
              ingredientNames: [],
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              productRepositoryProvider.overrideWithValue(syntheticRepo),
            ],
            child: const SkinSafeApp(),
          ),
        );
        await tester.pumpAndSettle();

        int readScoreFor(String productName) {
          final texts = tester
              .widgetList<Text>(
                find.descendant(
                  of: find.ancestor(
                    of: find.text(productName),
                    matching: find.byType(Card),
                  ),
                  matching: find.byType(Text),
                ),
              )
              .map((t) => t.data ?? '');
          return int.parse(texts.firstWhere((s) => int.tryParse(s) != null));
        }

        // 1) İlk profil (Kuru + Düşük + alerjen yok): Sözlükte alerjen rozeti yok
        await tester.tap(find.text('İçerik Sözlüğü'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'parfum');
        await tester.pumpAndSettle();
        expect(find.text('Parfüm'), findsOneWidget);
        expect(find.text('Profilinde Alerjen'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 2) Önerilen Ürünler'de alerjen uyarısı yok; ilk skoru kaydet
        await tester.tap(find.text('Önerilen Ürünler'));
        await tester.pumpAndSettle();
        expect(find.textContaining('alerjen uyarısı'), findsNothing);
        final initialCreamScore = readScoreFor('Parfümlü Zengin Krem');
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 3) Profil sekmesinde Akneli + Yüksek + Parfüm alerjisi kaydet
        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Akneli'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'Akneli'));
        await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Yüksek'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'Yüksek'));
        await tester.ensureVisible(find.widgetWithText(FilterChip, 'Parfüm'));
        await tester.tap(find.widgetWithText(FilterChip, 'Parfüm'));
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView).last, const Offset(0, -400));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Değişiklikleri Kaydet'));
        await tester.tap(find.text('Değişiklikleri Kaydet'));
        await tester.pumpAndSettle();
        expect(find.text('Cilt profilin kaydedildi.'), findsOneWidget);

        // 4) Ana Sayfa rozetleri aynı oturumda güncellenmiş olmalı
        await tester.tap(find.text('Ana Sayfa').last);
        await tester.pumpAndSettle();
        expect(find.text('Cilt Tipi: Akneli'), findsOneWidget);
        expect(find.text('Hassasiyet: Yüksek'), findsOneWidget);
        expect(find.text('1 alerjen'), findsOneWidget);

        // 5) İçerik Sözlüğü'nde artık 'Profilinde Alerjen' görünmeli
        await tester.tap(find.text('İçerik Sözlüğü'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'parfum');
        await tester.pumpAndSettle();
        expect(find.text('Parfüm'), findsOneWidget);
        expect(find.text('Profilinde Alerjen'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 6) Önerilen Ürünler'de skor düşmeli, uyarı görünmeli ve filtre çalışmalı
        await tester.tap(find.text('Önerilen Ürünler'));
        await tester.pumpAndSettle();
        expect(find.textContaining('alerjen uyarısı'), findsOneWidget);
        final updatedCreamScore = readScoreFor('Parfümlü Zengin Krem');
        expect(updatedCreamScore, lessThan(initialCreamScore));

        await tester.tap(find.text('Sadece Cildime Uygunlar'));
        await tester.pumpAndSettle();
        expect(find.text('Parfümlü Zengin Krem'), findsNothing);
        expect(find.text('Sade Bariyer Serumu'), findsOneWidget);
      },
    );
  });
}
