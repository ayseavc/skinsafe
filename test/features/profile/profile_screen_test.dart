import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/core/theme/app_theme.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/domain/models/sensitivity_level.dart';
import 'package:skinsafe/domain/models/skin_type.dart';
import 'package:skinsafe/domain/models/user_skin_profile.dart';
import 'package:skinsafe/features/profile/presentation/profile_screen.dart';

void main() {
  testWidgets('edits and persists skin profile and allergy selections', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      ProfileRepository.storageKey: jsonEncode(
        const UserSkinProfile(
          displayName: 'Deniz',
          skinType: SkinType.normal,
          sensitivityLevel: SensitivityLevel.low,
          allergens: ['alkol'],
          onboardingCompleted: true,
        ).toJson(),
      ),
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: SkinSafeTheme.lightTheme,
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Mevcut değerler yüklü
    expect(find.text('Deniz'), findsOneWidget);

    // İsim güncelle
    await tester.enterText(find.byType(TextField).first, 'Zeynep');

    // Cilt tipi ve hassasiyet değiştir
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Akneli'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Akneli'));
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Yüksek'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Yüksek'));
    await tester.pumpAndSettle();

    // Standart alerjenleri düzenle: alkol çıkar, parfüm & paraben ekle
    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Alkol'));
    await tester.tap(find.widgetWithText(FilterChip, 'Alkol'));
    await tester.tap(find.widgetWithText(FilterChip, 'Parfüm'));
    await tester.tap(find.widgetWithText(FilterChip, 'Paraben'));

    // Özel alerjen ekle ve sonra silinebilir olduğunu doğrula
    await tester.ensureVisible(find.text('Ekle'));
    await tester.enterText(find.byType(TextField).last, 'propolis');
    await tester.tap(find.text('Ekle'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'propolis'), findsOneWidget);

    // Kaydet
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Değişiklikleri Kaydet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Değişiklikleri Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Cilt profilin kaydedildi.'), findsOneWidget);

    const repo = ProfileRepository();
    final saved = await repo.loadProfile();
    expect(saved.displayName, 'Zeynep');
    expect(saved.skinType, SkinType.acneProne);
    expect(saved.sensitivityLevel, SensitivityLevel.high);
    expect(saved.allergens, isNot(contains('alkol')));
    expect(saved.allergens, containsAll(['parfum', 'paraben', 'propolis']));
  });
}
