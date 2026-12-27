import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/app/skinsafe_app.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/domain/models/user_skin_profile.dart';

void main() {
  testWidgets('renders 4 navigation tabs and switches between screens', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      ProfileRepository.storageKey: jsonEncode(
        UserSkinProfile.defaultProfile
            .copyWith(onboardingCompleted: true)
            .toJson(),
      ),
    });

    await tester.pumpWidget(const ProviderScope(child: SkinSafeApp()));
    await tester.pumpAndSettle();

    // Alt navigasyonda 4 Türkçe sekme görünür olmalı
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(find.text('Ana Sayfa'), findsWidgets);
    expect(find.text('Tara'), findsOneWidget);
    expect(find.text('Takvim'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    // Başlangıç ekranı: Ana Sayfa
    expect(find.text('SkinSafe ile Cildini Tanı'), findsOneWidget);

    // Tara sekmesine geç
    await tester.tap(find.text('Tara'));
    await tester.pumpAndSettle();
    expect(find.text('Ürün ve İçerik Tara'), findsOneWidget);

    // Takvim sekmesine geç
    await tester.tap(find.text('Takvim'));
    await tester.pumpAndSettle();
    expect(find.text('Ürün Takvimi'), findsOneWidget);

    // Profil sekmesine geç
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Cilt Profilim'), findsOneWidget);

    // Ana Sayfa sekmesine geri dön
    await tester.tap(find.text('Ana Sayfa').last);
    await tester.pumpAndSettle();
    expect(find.text('SkinSafe ile Cildini Tanı'), findsOneWidget);
  });
}
