import '../models/ingredient.dart';

/// INCI ayrıştırma ve sözlük eşleştirme sonucu.
class InciMatchResult {
  const InciMatchResult({required this.matched, required this.unknown});

  final List<Ingredient> matched;
  final List<String> unknown;
}

/// Kozmetik ürün içerik (INCI) metinlerini temizleyen ve sözlükle eşleştiren servis.
class InciParser {
  const InciParser();

  static final RegExp _leadingHeaderPattern = RegExp(
    r'^\s*(?:'
    r'(?:active\s+ingredients?|inactive\s+ingredients?|ingredients?|[İiIı][cçCÇ][İiIı]ndek[İiIı]ler|[İiIı][cçCÇ]er[İiIı]k|inci|composition|may\s+contain)'
    r'(?:\s*/\s*(?:ingredients?|[İiIı][cçCÇ][İiIı]ndek[İiIı]ler|[İiIı][cçCÇ]er[İiIı]k|inci))?'
    r'(?:\s*\(\s*\+/-\s*\))?'
    r'|\+/-\s*'
    r')\s*[:\-]?\s*',
    caseSensitive: false,
  );

  static final RegExp _separatorPattern = RegExp(
    r'(?<!\d),(?!\d)|[;\n\r•·●▪|]+',
  );

  static final RegExp _percentagePattern = RegExp(r'\s*\d+(?:[.,]\d+)?\s*%');
  static final RegExp _parentheticalPattern = RegExp(r'\(([^)]*)\)');
  static final RegExp _squareBracketPattern = RegExp(r'\[([^\]]*)\]');
  static final RegExp _whitespacePattern = RegExp(r'\s+');
  static final RegExp _hasWordCharPattern = RegExp(r'[a-zA-Z0-9çğıöşüÇĞİÖŞÜ]');
  static final RegExp _mayContainPrefixPattern = RegExp(
    r'^(?:may\s+contain(?:\s*\(\s*\+/-\s*\))?|içerebilir|[İiIı]cerebilir|\+/-\s*)\s*[:\-]?\s*',
    caseSensitive: false,
  );

  /// Ham INCI metnini temizlenmiş içerik isimleri listesine böler.
  List<String> parse(String rawText) {
    var cleaned = rawText.trim();
    if (cleaned.isEmpty) return const <String>[];

    // Başta bulunan "Ingredients:", "İçindekiler:", "Ingredients / İçindekiler:" vb. etiketleri temizle.
    cleaned = _stripLeadingHeaders(cleaned);

    final parts = cleaned.split(_separatorPattern);
    final results = <String>[];
    final seenNormalized = <String>{};

    for (final rawPart in parts) {
      final item = _balanceAndTrim(rawPart);
      if (item.isEmpty ||
          item.length < 2 ||
          !_hasWordCharPattern.hasMatch(item)) {
        continue;
      }

      final normalized = normalize(item);
      if (normalized.isEmpty || !seenNormalized.add(normalized)) continue;

      results.add(item);
    }

    return results;
  }

  String _stripLeadingHeaders(String input) {
    var current = input.trim();
    for (var i = 0; i < 3; i++) {
      final updated = current.replaceFirst(_leadingHeaderPattern, '').trim();
      if (updated == current) break;
      current = updated;
    }
    return current;
  }

  String _balanceAndTrim(String rawPart) {
    var item = rawPart.trim();
    item = item.replaceFirst(_mayContainPrefixPattern, '');
    item = item.replaceAll(_percentagePattern, '');
    item = item.replaceAll(RegExp(r'\+/-\s*'), '');
    item = item.replaceFirst(RegExp(r'^[\-\*\s:]+'), '');
    item = item.replaceFirst(RegExp(r'[\.\*\s:]+$'), '');

    // Tüm satır köşeli parantezle sarılıysa soy: "[CI 77891]" -> "CI 77891"
    while (item.startsWith('[') &&
        item.endsWith(']') &&
        item.indexOf('[', 1) == -1) {
      item = item.substring(1, item.length - 1).trim();
    }
    while (item.startsWith('[') && !item.contains(']')) {
      item = item.substring(1).trim();
    }
    while (item.endsWith(']') && !item.contains('[')) {
      item = item.substring(0, item.length - 1).trim();
    }
    while (item.startsWith('(') && !item.contains(')')) {
      item = item.substring(1).trim();
    }
    while (item.endsWith(')') && !item.contains('(')) {
      item = item.substring(0, item.length - 1).trim();
    }

    item = item.replaceFirst(RegExp(r'^[\-\*\s:]+'), '');
    item = item.replaceFirst(RegExp(r'[\.\*\s:]+$'), '');
    item = item.replaceAll(_whitespacePattern, ' ').trim();
    return item;
  }

  /// Türkçe karakter duyarlı normalizasyon (arama ve eşleştirme için).
  String normalize(String input) {
    return input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .toLowerCase()
        .replaceAll('’', "'")
        .replaceAll(RegExp(r'\s*-\s*'), '-')
        .replaceAll(_whitespacePattern, ' ')
        .trim();
  }

  /// Türkçe aksanlı karakterleri ASCII karşılıklarına indirger (`yağı` -> `yagi`).
  String foldDiacritics(String input) {
    return normalize(input)
        .replaceAll('ç', 'c')
        .replaceAll('ğ', 'g')
        .replaceAll('ö', 'o')
        .replaceAll('ş', 's')
        .replaceAll('ü', 'u');
  }

  /// Parantez içi, köşeli parantez ve `/` ile ayrılmış alternatif isim adaylarını üretir.
  List<String> buildLookupCandidates(String rawName) {
    final candidates = <String>{};

    void addCandidate(String value) {
      final cleaned = value
          .replaceFirst(RegExp(r'^[\-\*\s\[\(]+'), '')
          .replaceFirst(RegExp(r'[\.\*\s:\]\)]+$'), '')
          .replaceAll(_whitespacePattern, ' ')
          .trim();
      final norm = normalize(cleaned);
      if (norm.length >= 2 && _hasWordCharPattern.hasMatch(norm)) {
        candidates.add(norm);
        final folded = foldDiacritics(cleaned);
        if (folded.length >= 2 && folded != norm) {
          candidates.add(folded);
        }
      }
    }

    addCandidate(rawName);

    void extractBracketed(RegExp pattern, String openChar, String closeChar) {
      final matches = pattern.allMatches(rawName);
      if (matches.isEmpty) return;

      final without = rawName.replaceAll(pattern, ' ');
      addCandidate(without);

      for (final match in matches) {
        final inner = match.group(1) ?? '';
        addCandidate(inner);
        for (final sub in inner.split('/')) {
          addCandidate(sub);
        }
      }

      final flattened = rawName
          .replaceAll(openChar, ' ')
          .replaceAll(closeChar, ' ');
      addCandidate(flattened);
    }

    // "Aqua (Water)", "Butyrospermum Parkii (Shea) Butter", "CI 77891 (Titanium Dioxide)"
    extractBracketed(_parentheticalPattern, '(', ')');
    // "Niacinamide [Vitamin B3]"
    extractBracketed(_squareBracketPattern, '[', ']');

    // Hem `(...)` hem `[...]` bir arada varsa:
    if (_parentheticalPattern.hasMatch(rawName) &&
        _squareBracketPattern.hasMatch(rawName)) {
      final stripped = rawName
          .replaceAll(_parentheticalPattern, ' ')
          .replaceAll(_squareBracketPattern, ' ');
      addCandidate(stripped);
    }

    // "Parfum / Fragrance" gibi eğik çizgili alternatifleri ekle.
    if (rawName.contains('/')) {
      for (final segment in rawName.split('/')) {
        addCandidate(segment);
      }
    }

    return candidates.toList();
  }

  /// Verilen içerik isimlerini sözlükteki `Ingredient` nesneleriyle eşleştirir.
  InciMatchResult matchIngredients(
    List<String> rawNames,
    List<Ingredient> dictionary,
  ) {
    final lookupMap = <String, Ingredient>{};

    for (final ingredient in dictionary) {
      for (final key in buildLookupCandidates(ingredient.inciName)) {
        lookupMap.putIfAbsent(key, () => ingredient);
      }
      for (final key in buildLookupCandidates(ingredient.turkishName)) {
        lookupMap.putIfAbsent(key, () => ingredient);
      }
      for (final alias in ingredient.aliases) {
        for (final key in buildLookupCandidates(alias)) {
          lookupMap.putIfAbsent(key, () => ingredient);
        }
      }
    }

    final matched = <Ingredient>[];
    final matchedIds = <String>{};
    final unknown = <String>[];
    final unknownSeen = <String>{};

    for (final rawName in rawNames) {
      Ingredient? found;
      for (final candidate in buildLookupCandidates(rawName)) {
        final hit = lookupMap[candidate];
        if (hit != null) {
          found = hit;
          break;
        }
      }

      if (found != null) {
        if (matchedIds.add(found.id)) {
          matched.add(found);
        }
      } else {
        final norm = normalize(rawName);
        if (norm.isNotEmpty && unknownSeen.add(norm)) {
          unknown.add(rawName);
        }
      }
    }

    return InciMatchResult(matched: matched, unknown: unknown);
  }
}
