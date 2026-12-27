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
    r'^\s*(active\s+ingredients?|inactive\s+ingredients?|ingredients?|[İiIı]çindekiler|[İiIı]cindekiler|[İiIı]çerik|[İiIı]cerik|inci|composition)\s*[:\-]\s*',
    caseSensitive: false,
  );

  static final RegExp _separatorPattern = RegExp(
    r'(?<!\d),(?!\d)|[;\n\r•·●▪|]+',
  );

  static final RegExp _trailingNoisePattern = RegExp(r'[\.\*\s]+$');
  static final RegExp _leadingBulletPattern = RegExp(r'^[\-\*\s]+');
  static final RegExp _percentagePattern = RegExp(r'\s*\d+(?:[.,]\d+)?\s*%');
  static final RegExp _parentheticalPattern = RegExp(r'\(([^)]*)\)');
  static final RegExp _whitespacePattern = RegExp(r'\s+');

  /// Ham INCI metnini temizlenmiş içerik isimleri listesine böler.
  List<String> parse(String rawText) {
    var cleaned = rawText.trim();
    if (cleaned.isEmpty) return const <String>[];

    // Başta bulunan "Ingredients:", "İçindekiler:" vb. etiketleri temizle.
    cleaned = cleaned.replaceFirst(_leadingHeaderPattern, '');

    final parts = cleaned.split(_separatorPattern);
    final results = <String>[];
    final seenNormalized = <String>{};

    for (final rawPart in parts) {
      var item = rawPart.trim();
      item = item.replaceFirst(_leadingBulletPattern, '');
      item = item.replaceAll(_percentagePattern, '');
      item = item.replaceFirst(_trailingNoisePattern, '');
      item = item.replaceAll(_whitespacePattern, ' ').trim();

      if (item.isEmpty || item.length < 2) continue;

      final normalized = normalize(item);
      if (normalized.isEmpty || !seenNormalized.add(normalized)) continue;

      results.add(item);
    }

    return results;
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

  /// Parantez içi ve `/` ile ayrılmış alternatif isim adaylarını üretir.
  List<String> buildLookupCandidates(String rawName) {
    final candidates = <String>{};

    void addCandidate(String value) {
      final cleaned = value
          .replaceFirst(_trailingNoisePattern, '')
          .replaceAll(_whitespacePattern, ' ')
          .trim();
      final norm = normalize(cleaned);
      if (norm.length >= 2) {
        candidates.add(norm);
      }
    }

    addCandidate(rawName);

    // "Aqua (Water)" -> "Aqua", "Water"
    // "Butyrospermum Parkii (Shea) Butter" -> "Butyrospermum Parkii Butter", "Shea"
    final parenMatches = _parentheticalPattern.allMatches(rawName);
    if (parenMatches.isNotEmpty) {
      final withoutParens = rawName.replaceAll(_parentheticalPattern, ' ');
      addCandidate(withoutParens);

      for (final match in parenMatches) {
        final inner = match.group(1) ?? '';
        addCandidate(inner);
        for (final sub in inner.split('/')) {
          addCandidate(sub);
        }
      }

      // Parantezleri kaldırıp iç metni koru: "Butyrospermum Parkii Shea Butter"
      final flattened = rawName.replaceAll('(', ' ').replaceAll(')', ' ');
      addCandidate(flattened);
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
      final trKey = normalize(ingredient.turkishName);
      if (trKey.length >= 2) {
        lookupMap.putIfAbsent(trKey, () => ingredient);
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
