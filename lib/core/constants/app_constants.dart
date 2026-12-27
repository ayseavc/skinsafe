/// Uygulama genelinde kullanılan sabit değerler.
abstract final class AppConstants {
  static const String appName = 'SkinSafe';
  static const String appSubtitle = 'Cilt Analizi Akıllı Asistanı';
  static const String appVersion = '1.0.0';

  // Alt navigasyon sekme etiketleri
  static const String navHomeLabel = 'Ana Sayfa';
  static const String navScannerLabel = 'Tara';
  static const String navExpiryLabel = 'Takvim';
  static const String navProfileLabel = 'Profil';

  // Son kullanma tarihi eşiği (gün)
  static const int expiryWarningDays = 30;
}
