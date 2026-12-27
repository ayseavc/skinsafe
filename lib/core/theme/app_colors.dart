import 'package:material_ui/material_ui.dart';

/// SkinSafe tasarım sisteminin renk tokenları.
abstract final class AppColors {
  // Ana adaçayı yeşili ve ferah yüzey paleti
  static const Color primarySage = Color(0xFF4E7D67);
  static const Color primarySageDark = Color(0xFF39614E);
  static const Color softSageSurface = Color(0xFFEEF5F0);
  static const Color lightMintCard = Color(0xFFF6FAF7);
  static const Color background = Color(0xFFFAFCFA);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color borderSage = Color(0xFFD7E5DC);

  // Metin renkleri
  static const Color textPrimary = Color(0xFF1F2D27);
  static const Color textSecondary = Color(0xFF5F7068);

  // Semantik güvenlik renkleri
  static const Color safe = Color(0xFF2E8B57);
  static const Color safeSurface = Color(0xFFE8F6EE);

  static const Color caution = Color(0xFFD9822B);
  static const Color cautionSurface = Color(0xFFFFF4E5);

  static const Color risky = Color(0xFFD64545);
  static const Color riskySurface = Color(0xFFFDECEC);
}
