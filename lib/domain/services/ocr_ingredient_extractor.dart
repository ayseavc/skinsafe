/// Ambalaj fotoğrafından OCR ile okunan ham metinden INCI içerik listesini ayıklar.
class OcrIngredientExtractor {
  const OcrIngredientExtractor();

  static final RegExp _hyphenWrapPattern = RegExp(
    r'([A-Za-zÇĞİÖŞÜçğıöşü])-\s*\r?\n\s*([A-Za-zÇĞİÖŞÜçğıöşü])',
  );

  static final RegExp _headerStartPattern = RegExp(
    r'(?:active\s+ingredients?|ingredients?|[İiIı][cçCÇ][İiIı]ndek[İiIı]ler|[İiIı][cçCÇ]er[İiIı]k|icindekiler|inci|composition)\s*[:\-]?',
    caseSensitive: false,
  );

  static final RegExp _footerLinePattern = RegExp(
    r'^\s*(?:'
    r'made\s+in\b|manufactured\s+by\b|distributed\s+by\b|'
    r'men[sş]e[iı]\b|[uü]ret[iı]c[iı]\b|ithalat[cç][iı]\b|'
    r'directions?\b|how\s+to\s+use\b|usage\b|kullan[iı]m\b|'
    r'warning[s]?\b|caution\b|uyar[iı](?:lar)?\b|'
    r'keep\s+out\s+of\s+reach\b|[cç]ocuklar[iı]n\b|'
    r'for\s+external\s+use\b|haricen\s+kullan[iı]l[iı]r\b|'
    r'lot\b|batch\b|exp\.?\b|skt\b|www\.|https?://|@'
    r')',
    caseSensitive: false,
  );

  static final RegExp _packagingMetaLinePattern = RegExp(
    r'^\s*(?:\d+(?:[.,]\d+)?\s*(?:ml|mL|g|gr|oz|fl\.?\s*oz|e)\b|\d+\s*[mM]\s*$|\d{8,14}\s*$)',
    caseSensitive: false,
  );

  /// Ham OCR çıktısını temizleyip düzenlenebilir INCI metni olarak döner.
  String extract(String rawOcrText) {
    if (rawOcrText.trim().isEmpty) return '';

    // 1) Satır sonu tire bölünmelerini birleştir: "Niacina-\nmide" -> "Niacinamide"
    var normalized = rawOcrText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    for (var i = 0; i < 3; i++) {
      final joined = normalized.replaceAllMapped(
        _hyphenWrapPattern,
        (match) => '${match.group(1)}${match.group(2)}',
      );
      if (joined == normalized) break;
      normalized = joined;
    }

    // 2) "Ingredients:" / "İçindekiler:" / "INCI:" başlığını bulup üstteki pazarlama metnini at
    final headerMatch = _headerStartPattern.firstMatch(normalized);
    if (headerMatch != null) {
      normalized = normalized.substring(headerMatch.end).trim();
    }

    // 3) Alt kısımdaki menşei/uyarı/kullanım/web/hacim satırlarını kes
    final keptLines = <String>[];
    for (final rawLine in normalized.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (_footerLinePattern.hasMatch(line)) {
        if (keptLines.isNotEmpty) break;
        continue;
      }
      if (_packagingMetaLinePattern.hasMatch(line)) {
        continue;
      }
      keptLines.add(line);
    }

    final combined = keptLines
        .join(' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'\s*,\s*'), ', ')
        .trim();

    return combined;
  }
}
