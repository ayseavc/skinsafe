import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/core/theme/app_theme.dart';
import 'package:skinsafe/data/repositories/product_repository.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/data/repositories/repository_providers.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/features/recommendations/presentation/recommendations_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  ProductRepository buildSyntheticRepository() {
    return ProductRepository(
      seedProducts: const [
        Product(
          barcode: '1000000000001',
          name: 'Hafif Niasinamid Serumu',
          brand: 'AcneLab',
          category: 'Serum',
          rawIngredientsText:
              'Aqua, Niacinamide, Salicylic Acid, Zinc PCA, Glycerin',
          ingredientNames: [],
        ),
        Product(
          barcode: '1000000000002',
          name: 'Yoğun Parfümlü Kuru Cilt Kremi',
          brand: 'RichCare',
          category: 'Nemlendirici',
          rawIngredientsText:
              'Aqua, Butyrospermum Parkii Butter, Cocos Nucifera Oil, Parfum',
          ingredientNames: [],
        ),
        Product(
          barcode: '1000000000003',
          name: 'Yumuşak Bariyer Nemlendirici',
          brand: 'CalmSkin',
          category: 'Nemlendirici',
          rawIngredientsText:
              'Aqua, Glycerin, Ceramide NP, Sodium Hyaluronate, Panthenol',
          ingredientNames: [],
        ),
      ],
    );
  }

  group('RecommendationsScreen', () {
    testWidgets(
      'dynamically re-scores and reorders products based on user profile',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        // Profil A: Akneli + Yüksek Hassasiyet + Parfüm alerjisi
        SharedPreferences.setMockInitialValues({
          ProfileRepository.storageKey: jsonEncode(
            const UserSkinProfile(
              displayName: 'Ece',
              skinType: SkinType.acneProne,
              sensitivityLevel: SensitivityLevel.high,
              allergens: ['parfum'],
              onboardingCompleted: true,
            ).toJson(),
          ),
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              productRepositoryProvider.overrideWithValue(
                buildSyntheticRepository(),
              ),
            ],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const RecommendationsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final serumYAcne = tester
            .getTopLeft(find.text('Hafif Niasinamid Serumu'))
            .dy;
        final richCreamYAcne = tester
            .getTopLeft(find.text('Yoğun Parfümlü Kuru Cilt Kremi'))
            .dy;
        expect(serumYAcne, lessThan(richCreamYAcne));
        expect(find.textContaining('alerjen uyarısı'), findsOneWidget);

        // Profil A skorunu kontrol et
        final acneScoreText = tester
            .widgetList<Text>(
              find.descendant(
                of: find.ancestor(
                  of: find.text('Yoğun Parfümlü Kuru Cilt Kremi'),
                  matching: find.byType(Card),
                ),
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data ?? '')
            .firstWhere((s) => int.tryParse(s) != null);
        final acneRichCreamScore = int.parse(acneScoreText);

        // "Sadece Cildime Uygunlar" filtresini aç -> parfümlü ürün gizlenmeli
        await tester.tap(find.text('Sadece Cildime Uygunlar'));
        await tester.pumpAndSettle();
        expect(find.text('Yoğun Parfümlü Kuru Cilt Kremi'), findsNothing);
        expect(find.text('Hafif Niasinamid Serumu'), findsOneWidget);

        // Profil B: Kuru + Düşük Hassasiyet + alerjen yok (yeni oturum)
        SharedPreferences.setMockInitialValues({
          ProfileRepository.storageKey: jsonEncode(
            const UserSkinProfile(
              displayName: 'Selin',
              skinType: SkinType.dry,
              sensitivityLevel: SensitivityLevel.low,
              allergens: [],
              onboardingCompleted: true,
            ).toJson(),
          ),
        });

        await tester.pumpWidget(
          ProviderScope(
            key: const Key('dry_profile_scope'),
            overrides: [
              productRepositoryProvider.overrideWithValue(
                buildSyntheticRepository(),
              ),
            ],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const RecommendationsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Kuru cilt profilinde alerjen uyarısı olmamalı, skor yükselmiş olmalı
        expect(find.textContaining('alerjen uyarısı'), findsNothing);
        expect(find.text('3 ürün listeleniyor'), findsOneWidget);
        final dryScoreText = tester
            .widgetList<Text>(
              find.descendant(
                of: find.ancestor(
                  of: find.text('Yoğun Parfümlü Kuru Cilt Kremi'),
                  matching: find.byType(Card),
                ),
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data ?? '')
            .firstWhere((s) => int.tryParse(s) != null);
        final dryRichCreamScore = int.parse(dryScoreText);
        expect(dryRichCreamScore, greaterThan(acneRichCreamScore));

        // Kategori filtresi: Serum
        await tester.tap(find.widgetWithText(ChoiceChip, 'Serum'));
        await tester.pumpAndSettle();
        expect(find.text('Hafif Niasinamid Serumu'), findsOneWidget);
        expect(find.text('Yumuşak Bariyer Nemlendirici'), findsNothing);
        expect(find.text('Yoğun Parfümlü Kuru Cilt Kremi'), findsNothing);
      },
    );

    testWidgets(
      'opens ProductAnalysisScreen with matching product when tapping recommendation card',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({
          ProfileRepository.storageKey: jsonEncode(
            const UserSkinProfile(
              displayName: 'Ece',
              skinType: SkinType.acneProne,
              sensitivityLevel: SensitivityLevel.high,
              allergens: ['parfum'],
              onboardingCompleted: true,
            ).toJson(),
          ),
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              productRepositoryProvider.overrideWithValue(
                buildSyntheticRepository(),
              ),
            ],
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const RecommendationsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Hafif Niasinamid Serumu'));
        await tester.pumpAndSettle();

        expect(find.text('Ürün Analizi'), findsOneWidget);
        expect(find.text('Hafif Niasinamid Serumu'), findsOneWidget);
        expect(find.text('Cilt Uyumluluk Skoru'), findsOneWidget);
      },
    );
  });
}
