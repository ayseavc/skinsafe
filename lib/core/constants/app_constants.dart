/// Alerjen seçim seçeneği.
class AllergenOption {
  const AllergenOption({required this.key, required this.labelTr});

  final String key;
  final String labelTr;
}

/// Uygulama genelinde kullanılan sabit değerler.
abstract final class AppConstants {
  static const String appName = 'SkinSafe';
  static const String appSubtitle = 'Cilt Analizi Akıllı Asistanı';
  static const String appVersion = '1.1.0';

  // Alt navigasyon sekme etiketleri
  static const String navHomeLabel = 'Ana Sayfa';
  static const String navScannerLabel = 'Tara';
  static const String navExpiryLabel = 'Takvim';
  static const String navProfileLabel = 'Profil';

  // Son kullanma tarihi eşiği (gün)
  static const int expiryWarningDays = 30;

  // Standart alerjen grupları (skorlama motoru ile uyumlu anahtarlar)
  static const List<AllergenOption> standardAllergens = [
    AllergenOption(key: 'parfum', labelTr: 'Parfüm'),
    AllergenOption(key: 'alkol', labelTr: 'Alkol'),
    AllergenOption(key: 'paraben', labelTr: 'Paraben'),
    AllergenOption(key: 'sulfat', labelTr: 'Sülfat'),
    AllergenOption(key: 'silikon', labelTr: 'Silikon'),
    AllergenOption(key: 'esansiyel_yag', labelTr: 'Esansiyel Yağ'),
    AllergenOption(key: 'retinoid', labelTr: 'Retinoid'),
    AllergenOption(key: 'koruyucu', labelTr: 'Koruyucu'),
  ];
}
