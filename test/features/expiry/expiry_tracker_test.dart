import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/app/app_shell.dart';
import 'package:skinsafe/core/providers/clock_provider.dart';
import 'package:skinsafe/core/theme/app_theme.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/data/repositories/tracked_product_repository.dart';
import 'package:skinsafe/data/seed/ingredients_seed.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/domain/services/skin_analysis_engine.dart';
import 'package:skinsafe/features/analysis/presentation/product_analysis_screen.dart';
import 'package:skinsafe/features/expiry/presentation/expiry_screen.dart';
import 'package:skinsafe/features/expiry/presentation/tracked_product_detail_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TrackedProduct PAO edge cases', () {
    test(
      'handles 31 Jan, 31 Aug, and leap year PAO calculations accurately',
      () {
        expect(
          TrackedProduct.calculateExpiryFromPao(DateTime(2026, 1, 31), 6),
          DateTime(2026, 7, 31),
        );
        expect(
          TrackedProduct.calculateExpiryFromPao(DateTime(2026, 8, 31), 6),
          DateTime(2027, 2, 28),
        );
        expect(
          TrackedProduct.calculateExpiryFromPao(DateTime(2024, 2, 29), 12),
          DateTime(2025, 2, 28),
        );
      },
    );
  });

  group('ExpiryScreen & TrackedProductDetailScreen', () {
    testWidgets(
      'clamps expired countdown to 00:00:00:00 without negative values',
      (tester) async {
        final fixedNow = DateTime(2026, 6, 15, 10, 30, 0);
        final expiredProduct = TrackedProduct(
          id: 'exp_1',
          barcode: '1112223334445',
          productName: 'Süresi Dolan Tonik',
          brand: 'PureSkin',
          category: 'Tonik',
          openedAt: DateTime(2025, 6, 1),
          paoMonths: 12,
          expiryDate: DateTime(2026, 6, 10, 10, 30, 0),
          notes: 'Kullanımı durdur.',
        );

        SharedPreferences.setMockInitialValues({
          TrackedProductRepository.storageKey: jsonEncode([
            expiredProduct.toJson(),
          ]),
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [clockProvider.overrideWithValue(() => fixedNow)],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: TrackedProductDetailScreen(
                productId: expiredProduct.id,
                initialProduct: expiredProduct,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Süresi Doldu'), findsOneWidget);
        expect(find.text('Süre Doldu'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('countdown_days')),
            matching: find.text('00'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('countdown_hours')),
            matching: find.text('00'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('countdown_minutes')),
            matching: find.text('00'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('countdown_seconds')),
            matching: find.text('00'),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('-'), findsNothing);
      },
    );

    testWidgets(
      'classifies 30 vs 31 days boundary and responds to threshold changes',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fixedNow = DateTime(2026, 6, 1, 12, 0, 0);
        final exact30 = TrackedProduct(
          id: 'p_30',
          barcode: '100',
          productName: 'Otuz Günlük Serum',
          brand: 'BrandA',
          category: 'Serum',
          openedAt: DateTime(2025, 12, 1),
          expiryDate: fixedNow.add(const Duration(days: 30)),
        );
        final exact31 = TrackedProduct(
          id: 'p_31',
          barcode: '101',
          productName: 'Otuz Bir Günlük Krem',
          brand: 'BrandB',
          category: 'Nemlendirici',
          openedAt: DateTime(2025, 12, 1),
          expiryDate: fixedNow.add(const Duration(days: 31)),
        );
        final exact20 = TrackedProduct(
          id: 'p_20',
          barcode: '102',
          productName: 'Yirmi Günlük Jel',
          brand: 'BrandC',
          category: 'Temizleyici',
          openedAt: DateTime(2025, 12, 1),
          expiryDate: fixedNow.add(const Duration(days: 20)),
        );

        SharedPreferences.setMockInitialValues({
          TrackedProductRepository.storageKey: jsonEncode([
            exact20.toJson(),
            exact30.toJson(),
            exact31.toJson(),
          ]),
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [clockProvider.overrideWithValue(() => fixedNow)],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const ExpiryScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Varsayılan 30 gün eşiğinde: 20 ve 30 -> Yaklaşıyor, 31 -> Güvenli
        await tester.tap(find.text('Güvenli (>30 gün)'));
        await tester.pumpAndSettle();
        expect(find.text('Otuz Bir Günlük Krem'), findsOneWidget);
        expect(find.text('Otuz Günlük Serum'), findsNothing);
        expect(find.text('Yirmi Günlük Jel'), findsNothing);

        final expiringChip = find.text('Yaklaşıyor (<=30 gün)');
        await tester.ensureVisible(expiringChip);
        await tester.pumpAndSettle();
        await tester.tap(expiringChip);
        await tester.pumpAndSettle();
        expect(find.text('Otuz Günlük Serum'), findsOneWidget);
        expect(find.text('Yirmi Günlük Jel'), findsOneWidget);
        expect(find.text('Otuz Bir Günlük Krem'), findsNothing);

        // Eşiği 15 güne indir: artık 20 günlük jel de Güvenli (>15 gün) olur
        await tester.ensureVisible(find.text('15 Gün'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('15 Gün'));
        await tester.pumpAndSettle();
        final safe15Chip = find.text('Güvenli (>15 gün)');
        await tester.ensureVisible(safe15Chip);
        await tester.pumpAndSettle();
        await tester.tap(safe15Chip);
        await tester.pumpAndSettle();
        expect(find.text('Yirmi Günlük Jel'), findsOneWidget);
        expect(find.text('Otuz Günlük Serum'), findsOneWidget);
        expect(find.text('Otuz Bir Günlük Krem'), findsOneWidget);
      },
    );

    testWidgets(
      'loads sample products from empty state, edits item, and deletes persistently',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fixedNow = DateTime(2026, 5, 10, 9, 0, 0);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [clockProvider.overrideWithValue(() => fixedNow)],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const ExpiryScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Henüz takip ettiğin ürün yok'), findsOneWidget);
        expect(find.text('Ürün Ekle'), findsOneWidget);
        expect(find.text('Barkod Tara'), findsOneWidget);

        // Örnek ürünleri yükle
        await tester.tap(find.text('Örnek Ürünleri Yükle'));
        await tester.pumpAndSettle();

        expect(find.textContaining('SKT Uyarısı:'), findsOneWidget);
        expect(find.text('Acne Cleanse Yüz Yıkama Jeli'), findsOneWidget);
        expect(find.text('Brightening Serum'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Hydra Boost Nemlendirici Jel'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Hydra Boost Nemlendirici Jel'), findsOneWidget);

        const repo = TrackedProductRepository();
        expect((await repo.getAll()).length, 3);

        // En erken SKT (Acne Cleanse) kartına geri kaydır ve düzenle
        await tester.scrollUntilVisible(
          find.text('Acne Cleanse Yüz Yıkama Jeli'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Düzenle').first);
        await tester.pumpAndSettle();
        expect(find.text('Ürünü Düzenle'), findsOneWidget);

        final nameField = find.widgetWithText(TextFormField, 'Ürün Adı *');
        await tester.enterText(nameField, 'Güncellenmiş Temizleyici');
        await tester.scrollUntilVisible(
          find.text('Değişiklikleri Kaydet'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('Değişiklikleri Kaydet'));
        await tester.pumpAndSettle();

        expect(find.text('Güncellenmiş Temizleyici'), findsOneWidget);
        final afterEdit = await repo.getAll();
        expect(
          afterEdit.any((e) => e.productName == 'Güncellenmiş Temizleyici'),
          isTrue,
        );

        // Onaylı sil
        await tester.tap(find.byTooltip('Sil').first);
        await tester.pumpAndSettle();
        expect(find.text('Ürünü Sil'), findsOneWidget);
        await tester.tap(find.widgetWithText(ElevatedButton, 'Sil'));
        await tester.pumpAndSettle();

        expect(find.text('Güncellenmiş Temizleyici'), findsNothing);
        expect((await repo.getAll()).length, 2);
      },
    );

    testWidgets(
      'syncs immediately when adding a product from ProductAnalysisScreen',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fixedNow = DateTime(2026, 4, 1, 10, 0, 0);
        const product = Product(
          barcode: '8680999111222',
          name: 'Anlık Senkron Kremi',
          brand: 'PureSkin',
          category: 'Nemlendirici',
          rawIngredientsText: 'Aqua, Glycerin, Niacinamide',
          ingredientNames: ['Aqua', 'Glycerin', 'Niacinamide'],
        );
        const engine = SkinAnalysisEngine();
        final analysis = engine.analyze(
          product: product,
          profile: UserSkinProfile.defaultProfile,
          dictionary: kSeedIngredients,
        );

        SharedPreferences.setMockInitialValues({
          ProfileRepository.storageKey: jsonEncode(
            UserSkinProfile.defaultProfile
                .copyWith(onboardingCompleted: true)
                .toJson(),
          ),
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [clockProvider.overrideWithValue(() => fixedNow)],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const AppShell(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Önce Takvim sekmesini açıp boş olduğunu doğrula
        await tester.tap(find.text('Takvim'));
        await tester.pumpAndSettle();
        expect(find.text('Henüz takip ettiğin ürün yok'), findsOneWidget);

        // ProductAnalysisScreen push et ve "Ürünlerime Ekle" yap
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => ProductAnalysisScreen(result: analysis),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Ürünlerime Ekle'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Ürünlerime Ekle'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Takvime Kaydet'));
        await tester.pumpAndSettle();

        // Geri dönünce Takvim sekmesi anında güncellenmiş olmalı
        navigator.pop();
        await tester.pumpAndSettle();

        expect(find.text('Anlık Senkron Kremi'), findsOneWidget);
        expect(find.text('Henüz takip ettiğin ürün yok'), findsNothing);
      },
    );

    testWidgets(
      'ticks live countdown every second and disposes timer cleanly on pop',
      (tester) async {
        var currentNow = DateTime(2026, 7, 1, 12, 0, 10);
        final futureProduct = TrackedProduct(
          id: 'live_1',
          barcode: '9998887776665',
          productName: 'Canlı Geri Sayım Serumu',
          brand: 'PureSkin',
          category: 'Serum',
          openedAt: DateTime(2026, 1, 1),
          paoMonths: 12,
          expiryDate: DateTime(2026, 7, 3, 12, 0, 15),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [clockProvider.overrideWithValue(() => currentNow)],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => TrackedProductDetailScreen(
                              productId: futureProduct.id,
                              initialProduct: futureProduct,
                            ),
                          ),
                        );
                      },
                      child: const Text('Detayı Aç'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Detayı Aç'));
        await tester.pumpAndSettle();

        // Başlangıçta 2 gün, 0 saat, 0 dakika, 5 saniye
        expect(
          find.descendant(
            of: find.byKey(const Key('countdown_days')),
            matching: find.text('02'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('countdown_seconds')),
            matching: find.text('05'),
          ),
          findsOneWidget,
        );

        // Saati 1 saniye ileri al ve Timer tick'ini tetikle
        currentNow = currentNow.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));

        expect(
          find.descendant(
            of: find.byKey(const Key('countdown_seconds')),
            matching: find.text('04'),
          ),
          findsOneWidget,
        );

        // Detay ekranını kapat; açık Timer kalırsa flutter_test fail edecektir
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Detayı Aç'), findsOneWidget);
      },
    );
  });
}
