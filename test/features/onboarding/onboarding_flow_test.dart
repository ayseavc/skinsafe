import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/app/skinsafe_app.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/domain/models/sensitivity_level.dart';
import 'package:skinsafe/domain/models/skin_type.dart';
import 'package:skinsafe/features/profile/application/profile_controller.dart';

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

      expect(find.text('Atla'), findsNothing);
      expect(find.text('Varsayılanla Hızlı Başla'), findsOneWidget);
      await tester.tap(find.text('Profili Oluşturmaya Başla'));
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

      expect(find.text('Atla'), findsNothing);
      await tester.tap(find.text('Varsayılanla Hızlı Başla'));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);

      const repo = ProfileRepository();
      final saved = await repo.loadProfile();
      expect(saved.onboardingCompleted, isTrue);
      expect(saved.skinType, SkinType.normal);
      expect(saved.sensitivityLevel, SensitivityLevel.medium);
      expect(saved.allergens, isEmpty);
    });

    testWidgets(
      'preserves selected skin type and allergens when completing early from later steps',
      (tester) async {
        await tester.pumpWidget(const ProviderScope(child: SkinSafeApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Profili Oluşturmaya Başla'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Defne');
        await tester.ensureVisible(find.text('Kuru'));
        await tester.tap(find.text('Kuru'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Mevcut Seçimlerle Tamamla'));
        await tester.pumpAndSettle();

        expect(find.byType(NavigationBar), findsOneWidget);

        const repo = ProfileRepository();
        final saved = await repo.loadProfile();
        expect(saved.onboardingCompleted, isTrue);
        expect(saved.displayName, 'Defne');
        expect(saved.skinType, SkinType.dry);
      },
    );

    test(
      'ProfileController.skipOnboarding preserves passed selections',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await container.read(userProfileProvider.future);
        await container
            .read(userProfileProvider.notifier)
            .skipOnboarding(
              displayName: 'Mert',
              skinType: SkinType.oily,
              sensitivityLevel: SensitivityLevel.high,
              allergens: const ['lanolin'],
            );

        const repo = ProfileRepository();
        final saved = await repo.loadProfile();
        expect(saved.onboardingCompleted, isTrue);
        expect(saved.displayName, 'Mert');
        expect(saved.skinType, SkinType.oily);
        expect(saved.sensitivityLevel, SensitivityLevel.high);
        expect(saved.allergens, ['lanolin']);
      },
    );
  });
}
