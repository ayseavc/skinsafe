/// Kullanıcının cilt hassasiyet düzeyi.
enum SensitivityLevel {
  low('Düşük', 0.8),
  medium('Orta', 1.0),
  high('Yüksek', 1.35);

  const SensitivityLevel(this.labelTr, this.penaltyMultiplier);

  final String labelTr;
  final double penaltyMultiplier;

  static SensitivityLevel fromKey(String? key) {
    return switch (key?.trim().toLowerCase()) {
      'low' || 'dusuk' || 'düşük' => SensitivityLevel.low,
      'high' || 'yuksek' || 'yüksek' => SensitivityLevel.high,
      _ => SensitivityLevel.medium,
    };
  }
}
