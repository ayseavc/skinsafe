import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsafe/core/theme/app_theme.dart';
import 'package:skinsafe/data/repositories/profile_repository.dart';
import 'package:skinsafe/domain/models/models.dart';
import 'package:skinsafe/features/dictionary/presentation/dictionary_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('DictionaryScreen', () {
    testWidgets(
      'supports Turkish case/diacritic-insensitive and alias search with empty state reset',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const DictionaryScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final searchField = find.byType(TextField);

        // Aksansız ve büyük İ harfli Türkçe arama: NİASİNAMİD
        await tester.enterText(searchField, 'NİASİNAMİD');
        await tester.pumpAndSettle();
        expect(find.text('Niasinamid (B3 Vitamini)'), findsOneWidget);

        // Alias arama: Vitamin B3
        await tester.enterText(searchField, 'Vitamin B3');
        await tester.pumpAndSettle();
        expect(find.text('Niasinamid (B3 Vitamini)'), findsOneWidget);

        // Parantez içi alternatif isim eşleşmesi: Aqua (Water)
        await tester.enterText(searchField, 'Aqua (Water)');
        await tester.pumpAndSettle();
        expect(find.text('Su'), findsOneWidget);

        // Aksansız 'parfum' -> 'Parfüm'
        await tester.enterText(searchField, 'parfum');
        await tester.pumpAndSettle();
        expect(find.text('Parfüm'), findsOneWidget);

        // Boş arama sonucu ekranı ve Filtreyi Temizle
        await tester.enterText(searchField, 'bulunamayan_xyz_123');
        await tester.pumpAndSettle();
        expect(
          find.text('Aramanla eşleşen içerik bulunamadı.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Filtreyi Temizle'));
        await tester.pumpAndSettle();
        expect(find.text('Aramanla eşleşen içerik bulunamadı.'), findsNothing);
      },
    );

    testWidgets(
      'flags profile allergen matches and displays full ingredient detail sheet',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({
          ProfileRepository.storageKey: jsonEncode(
            const UserSkinProfile(
              displayName: 'Deniz',
              skinType: SkinType.sensitive,
              sensitivityLevel: SensitivityLevel.high,
              allergens: ['parfum'],
              onboardingCompleted: true,
            ).toJson(),
          ),
        });

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: SkinSafeTheme.lightTheme,
              home: const DictionaryScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'parfum');
        await tester.pumpAndSettle();

        expect(find.text('Parfüm'), findsOneWidget);
        expect(find.text('Profilinde Alerjen'), findsOneWidget);

        // Detay bottom-sheet'i aç
        await tester.tap(find.text('Parfüm'));
        await tester.pumpAndSettle();

        expect(find.text('Görevi'), findsOneWidget);
        expect(find.text('Komedojenik Derece'), findsOneWidget);
        expect(find.textContaining('/ 5'), findsOneWidget);
        expect(find.text('Alternatif İsimler'), findsOneWidget);
        expect(find.text('Alerjen Grupları'), findsOneWidget);
      },
    );
  });
}
