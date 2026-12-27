/// Kullanıcı cilt tipi seçenekleri.
enum SkinType {
  oily('Yağlı'),
  dry('Kuru'),
  combination('Karma'),
  sensitive('Hassas'),
  acneProne('Akneli'),
  normal('Normal');

  const SkinType(this.labelTr);

  final String labelTr;

  static SkinType fromKey(String? key) {
    return switch (key?.trim().toLowerCase()) {
      'oily' || 'yagli' || 'yağlı' => SkinType.oily,
      'dry' || 'kuru' => SkinType.dry,
      'combination' || 'karma' => SkinType.combination,
      'sensitive' || 'hassas' => SkinType.sensitive,
      'acneprone' || 'acne_prone' || 'akneli' => SkinType.acneProne,
      _ => SkinType.normal,
    };
  }
}
