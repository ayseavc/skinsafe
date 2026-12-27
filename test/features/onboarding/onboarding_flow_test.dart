import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/app/skinsafe_app.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/domain/models/sensitivity_level.dart';
import 'package:skinsafe/domain/models/skin_type.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('OnboardingScreen flow', () {
    testWidgets('completes multi-step setup and persists user profile', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: SkinSafeApp()));
      await tester.pumpAndSettle();

      // Adım 1: Değer önerileri görünür
      expect(find.text('SkinSafe’e Hoş Geldin'), findsOneWidget);
      expect(find.text('Ürün içeriklerini analiz et'), findsOneWidget);
      expect(find.text('Alerji risklerini öğren'), findsOneWidget);
      expect(find.text('Cilt tipine uygun seçimler yap'), findsOneWidget);
      expect(find.text('Son kullanım tarihlerini takip et'), findsOneWidget);

      await tester.tap(find.text('Profilimi Oluştur'));
      await tester.pumpAndSettle();

      // Adım 2: İsim ve cilt tipi
      await tester.enterText(find.byType(TextField), 'Elif');
      await tester.ensureVisible(find.text('Karma'));
      await tester.tap(find.text('Karma'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Devam Et'));
      await tester.pumpAndSettle();

      // Adım 3: Hassasiyet düzeyi
      await tester.tap(find.text('Yüksek'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Devam Et'));
      await tester.pumpAndSettle();

      // Adım 4: Alerji profili + özel alerjen
      await tester.tap(find.text('Parfüm'));
      await tester.tap(find.text('Paraben'));
      await tester.enterText(find.byType(TextField), 'lanolin');
      await tester.tap(find.text('Ekle'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kurulumu Tamamla'));
      await tester.pumpAndSettle();

      // AppShell'e geçiş
      expect(find.byType(NavigationBar), findsOneWidget);

      const repo = ProfileRepository();
      final saved = await repo.loadProfile();
      expect(saved.onboardingCompleted, isTrue);
      expect(saved.displayName, 'Elif');
      expect(saved.skinType, SkinType.combination);
      expect(saved.sensitivityLevel, SensitivityLevel.high);
      expect(saved.allergens, containsAll(['parfum', 'paraben', 'lanolin']));
    });

    testWidgets('skips onboarding with default profile and enters AppShell', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: SkinSafeApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Atla / Varsayılan Profille Devam Et'));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);

      const repo = ProfileRepository();
      final saved = await repo.loadProfile();
      expect(saved.onboardingCompleted, isTrue);
      expect(saved.skinType, SkinType.normal);
      expect(saved.sensitivityLevel, SensitivityLevel.medium);
      expect(saved.allergens, isEmpty);
    });
  });
}
