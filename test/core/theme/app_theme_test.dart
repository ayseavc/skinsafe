import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skinsafe/core/theme/app_colors.dart';
import 'package:skinsafe/core/theme/app_theme.dart';

void main() {
  group('AppColors & SkinSafeTheme', () {
    test('defines expected sage green and neutral palette tokens', () {
      expect(AppColors.primarySage, const Color(0xFF4E7D67));
      expect(AppColors.softSageSurface, const Color(0xFFEEF5F0));
      expect(AppColors.lightMintCard, const Color(0xFFF6FAF7));
      expect(AppColors.background, const Color(0xFFFAFCFA));
      expect(AppColors.textPrimary, const Color(0xFF1F2D27));
      expect(AppColors.textSecondary, const Color(0xFF5F7068));
    });

    test('defines semantic safety color tokens', () {
      expect(AppColors.safe, const Color(0xFF2E8B57));
      expect(AppColors.caution, const Color(0xFFD9822B));
      expect(AppColors.risky, const Color(0xFFD64545));
      expect(AppColors.safeSurface, isNot(equals(AppColors.background)));
      expect(AppColors.cautionSurface, isNot(equals(AppColors.background)));
      expect(AppColors.riskySurface, isNot(equals(AppColors.background)));
    });

    test('configures Material 3 light theme with rounded sage cards', () {
      final theme = SkinSafeTheme.lightTheme;

      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.colorScheme.primary, AppColors.primarySage);
      expect(theme.colorScheme.onSurface, AppColors.textPrimary);
      expect(theme.colorScheme.error, AppColors.risky);
      expect(theme.cardTheme.color, AppColors.lightMintCard);
      expect(theme.cardTheme.elevation, 0);

      final shape = theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(16));
    });
  });
}
