/// İçerik güvenlik derecesi.
enum SafetyLevel {
  safe('Güvenli'),
  caution('Dikkat'),
  risky('Riskli');

  const SafetyLevel(this.labelTr);

  final String labelTr;

  static SafetyLevel fromKey(String? key) {
    return switch (key?.trim().toLowerCase()) {
      'safe' || 'guvenli' || 'güvenli' => SafetyLevel.safe,
      'risky' || 'riskli' => SafetyLevel.risky,
      _ => SafetyLevel.caution,
    };
  }
}
