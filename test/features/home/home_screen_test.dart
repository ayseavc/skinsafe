import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/app/skinsafe_app.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/data/repositories/scan_history_repository.dart';
import 'package:skinsafe/domain/models/analysis_result.dart';
import 'package:skinsafe/domain/models/scan_history_entry.dart';
import 'package:skinsafe/domain/models/sensitivity_level.dart';
import 'package:skinsafe/domain/models/skin_type.dart';
import 'package:skinsafe/domain/models/user_skin_profile.dart';

void main() {
  Map<String, Object> seedProfile(UserSkinProfile profile) => {
    ProfileRepository.storageKey: jsonEncode(profile.toJson()),
  };

  group('HomeScreen dashboard', () {
    testWidgets(
      'shows personalized greeting, profile badges, and empty scan state',
      (tester) async {
        SharedPreferences.setMockInitialValues(
          seedProfile(
            const UserSkinProfile(
              displayName: 'Elif',
              skinType: SkinType.combination,
              sensitivityLevel: SensitivityLevel.high,
              allergens: ['parfum', 'paraben'],
              onboardingCompleted: true,
            ),
          ),
        );

        await tester.pumpWidget(const ProviderScope(child: SkinSafeApp()));
        await tester.pumpAndSettle();

        expect(find.text('Merhaba, Elif'), findsOneWidget);
        expect(find.text('Cilt Tipi: Karma'), findsOneWidget);
        expect(find.text('Hassasiyet: Yüksek'), findsOneWidget);
        expect(find.text('2 alerjen'), findsOneWidget);

        // 6 hızlı işlem kartı
        expect(find.text('Barkod Tara'), findsOneWidget);
        expect(find.text('Alerji Profilim'), findsOneWidget);
        expect(find.text('Cilt Tipim'), findsOneWidget);
        expect(find.text('Önerilen Ürünler'), findsOneWidget);
        expect(find.text('İçerik Sözlüğü'), findsOneWidget);
        expect(find.text('Son Kullanım Takibi'), findsOneWidget);

        // Boş tarama durumu (ekranı aşağı kaydır)
        await tester.scrollUntilVisible(
          find.text('Henüz tarama yapmadın'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Henüz tarama yapmadın'), findsOneWidget);
      },
    );

    testWidgets('shows guest greeting and recent scan items when available', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        ...seedProfile(
          UserSkinProfile.defaultProfile.copyWith(onboardingCompleted: true),
        ),
        ScanHistoryRepository.storageKey: jsonEncode([
          ScanHistoryEntry(
            id: 'scan1',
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

      expect(find.text('Merhaba!'), findsOneWidget);
      expect(find.text('Alerjen yok'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hydra Boost Nemlendirici Jel'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hydra Boost Nemlendirici Jel'), findsOneWidget);
      expect(find.text('95'), findsOneWidget);
    });

    testWidgets('quick action cards switch tabs and open preview screens', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues(
        seedProfile(
          UserSkinProfile.defaultProfile.copyWith(onboardingCompleted: true),
        ),
      );

      await tester.pumpWidget(const ProviderScope(child: SkinSafeApp()));
      await tester.pumpAndSettle();

      // Barkod Tara -> Tara sekmesi
      await tester.tap(find.text('Barkod Tara'));
      await tester.pumpAndSettle();
      expect(find.text('Ürün ve İçerik Tara'), findsOneWidget);

      // Ana Sayfa'ya dön, Son Kullanım Takibi -> Takvim sekmesi
      await tester.tap(find.text('Ana Sayfa').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Son Kullanım Takibi'));
      await tester.pumpAndSettle();
      expect(find.text('Ürün Takvimi'), findsOneWidget);

      // Ana Sayfa'ya dön, Alerji Profilim -> Profil sekmesi (Alerji Profilim odaklı)
      await tester.tap(find.text('Ana Sayfa').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alerji Profilim'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilterChip, 'Parfüm'), findsOneWidget);

      // Ana Sayfa'ya dön, Cilt Tipim -> Profil sekmesi (Cilt Tipim odaklı)
      await tester.tap(find.text('Ana Sayfa').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cilt Tipim'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'Karma'), findsOneWidget);

      // Ana Sayfa'ya dön, Önerilen Ürünler -> Navigator route
      await tester.tap(find.text('Ana Sayfa').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Önerilen Ürünler'));
      await tester.pumpAndSettle();
      expect(find.text('Önerilen Ürünler'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // İçerik Sözlüğü -> Navigator route
      await tester.tap(find.text('İçerik Sözlüğü'));
      await tester.pumpAndSettle();
      expect(find.text('Güvenli'), findsWidgets);
    });
  });
}
