import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/app/skinsafe_app.dart';
import 'package:skinsafe/core/theme/app_theme.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/data/repositories/scan_history_repository.dart';
import 'package:skinsafe/data/repositories/tracked_product_repository.dart';
import 'package:skinsafe/data/seed/ingredients_seed.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/domain/services/skin_analysis_engine.dart';
import 'package:skinsafe/features/analysis/presentation/product_analysis_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AnalysisResult buildRiskySyntheticResult() {
    const engine = SkinAnalysisEngine();
    const externalProduct = Product(
      barcode: '4009998887771',
      name: 'Sentetik Parfümlü Bakım Kremi',
      brand: 'ExternalBrand',
      category: 'Nemlendirici',
      rawIngredientsText:
          'Aqua, Glycerin, Parfum, Methylparaben, Sodium Lauryl Sulfate, '
          'Xylitylglucoside, Tetrasodium EDTA',
      ingredientNames: [],
      source: ProductSource.openBeautyFacts,
    );
    const sensitiveProfile = UserSkinProfile(
      displayName: 'Test Kullanıcısı',
      skinType: SkinType.sensitive,
      sensitivityLevel: SensitivityLevel.high,
      allergens: ['parfüm', 'paraben', 'sülfat'],
      onboardingCompleted: true,
    );
    return engine.analyze(
      product: externalProduct,
      profile: sensitiveProfile,
      dictionary: kSeedIngredients,
    );
  }

  group('ProductAnalysisScreen & IngredientAnalysisScreen', () {
    testWidgets(
      'displays external source, low score, allergy warnings, and navigates to ingredient filter view',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final result = buildRiskySyntheticResult();
        expect(result.verdict, CompatibilityVerdict.uygunDegil);
        expect(result.unknownIngredients.length, 2);
        expect(result.allergyWarnings.length, 3);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: ProductAnalysisScreen(result: result),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Open Beauty Facts'), findsOneWidget);
        expect(find.text('Sentetik Parfümlü Bakım Kremi'), findsOneWidget);
        expect(find.text('Uygun Değil'), findsOneWidget);
        expect(find.text('Alerji Profiline Göre Uyarılar'), findsOneWidget);
        expect(find.text('Bilinmeyen: 2'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Cilt Tipine Uygunluk'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Cilt Tipine Uygunluk'), findsOneWidget);
        expect(find.text('Hassas Cilt Uygunluğu'), findsOneWidget);

        // İçerik Analizi ekranına geç
        await tester.scrollUntilVisible(
          find.text('İçeriği İncele'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('İçeriği İncele'));
        await tester.pumpAndSettle();

        expect(find.text('İçerik Analizi'), findsOneWidget);
        expect(find.textContaining('Tümü ('), findsOneWidget);
        expect(find.textContaining('Güvenli ('), findsOneWidget);
        expect(find.textContaining('Riskli ('), findsOneWidget);
        expect(find.text('Bilinmeyen (2)'), findsOneWidget);

        // Riskli filtresine geç ve açıklama genişlet
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(-260, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Riskli (3)'));
        await tester.pumpAndSettle();
        expect(find.text('Parfüm'), findsOneWidget);
        await tester.tap(find.text('Parfüm'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Hassas veya alerjik ciltlerde'),
          findsOneWidget,
        );

        // Bilinmeyen filtresine geç (yatay chip listesini kaydır)
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(-500, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bilinmeyen (2)'));
        await tester.pumpAndSettle();
        expect(find.text('Xylitylglucoside'), findsOneWidget);
        expect(find.text('Tetrasodium EDTA'), findsOneWidget);
      },
    );

    testWidgets(
      'adds analyzed product to TrackedProductRepository via bottom sheet',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final result = buildRiskySyntheticResult();

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: ProductAnalysisScreen(result: result),
            ),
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

        expect(find.text('SKT Takibine Ekle'), findsOneWidget);
        await tester.tap(find.text('24 Ay'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Takvime Kaydet'));
        await tester.pumpAndSettle();

        expect(find.text('Ürün takvimine eklendi.'), findsOneWidget);

        const trackedRepo = TrackedProductRepository();
        final saved = await trackedRepo.getAll();
        expect(saved.length, 1);
        expect(saved.first.barcode, '4009998887771');
        expect(saved.first.paoMonths, 24);
      },
    );

    testWidgets(
      'tapping a recent scan item on HomeScreen opens ProductAnalysisScreen',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({
          ProfileRepository.storageKey: jsonEncode(
            UserSkinProfile.defaultProfile
                .copyWith(onboardingCompleted: true)
                .toJson(),
          ),
          ScanHistoryRepository.storageKey: jsonEncode([
            ScanHistoryEntry(
              id: 'h1',
              barcode: '8680125456769',
              productName: 'Hydra Boost Nemlendirici Jel',
              brand: 'PureSkin',
              compatibilityScore: 95,
              verdict: CompatibilityVerdict.uygun,
              scannedAt: DateTime(2026, 12, 20),
            ).toJson(),
          ]),
        });

        await tester.pumpWidget(const ProviderScope(child: SkinSafeApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Hydra Boost Nemlendirici Jel'));
        await tester.pumpAndSettle();

        expect(find.text('Ürün Analizi'), findsOneWidget);
        expect(find.text('Hydra Boost Nemlendirici Jel'), findsOneWidget);
      },
    );
  });
}
