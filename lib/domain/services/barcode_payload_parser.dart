/// Barkod / QR / DataMatrix içeriğinin sınıflandırılmış türü.
enum BarcodePayloadKind {
  retailBarcode,
  gs1Gtin,
  urlBarcode,
  unsupportedQr,
  invalid,
}

/// Ayrıştırılmış ve normalize edilmiş barkod / QR verisi.
class ParsedBarcodePayload {
  const ParsedBarcodePayload({
    required this.rawValue,
    required this.kind,
    this.primaryBarcode,
    this.lookupCandidates = const <String>[],
  });

  final String rawValue;
  final BarcodePayloadKind kind;
  final String? primaryBarcode;
  final List<String> lookupCandidates;

  bool get isUsable =>
      primaryBarcode != null &&
      primaryBarcode!.isNotEmpty &&
      (kind == BarcodePayloadKind.retailBarcode ||
          kind == BarcodePayloadKind.gs1Gtin ||
          kind == BarcodePayloadKind.urlBarcode);

  bool get isUnsupportedQr => kind == BarcodePayloadKind.unsupportedQr;
}

/// Perakende barkod (EAN/UPC), GS1 DataMatrix/QR ve URL içi barkod ayrıştırıcı.
class BarcodePayloadParser {
  const BarcodePayloadParser._();

  static final RegExp _invisibleCharsPattern = RegExp(
    r'[\u200B-\u200F\u202A-\u202E\u2060\uFEFF]',
  );
  static final RegExp _symbologyPrefixPattern = RegExp(
    r'^(?:\](?:d2|C1|Q3|e0|E0)|\u001D)+',
  );
  static final RegExp _parenthesizedGtinPattern = RegExp(r'\(01\)\s*(\d{14})');
  static final RegExp _rawGs1GtinPattern = RegExp(
    r'^01(\d{14})(?:$|[\u001D]|(?:10|11|15|17|21|30|37).+)',
  );
  static final RegExp _urlPrefixPattern = RegExp(
    r'^(?:https?://|www\.)',
    caseSensitive: false,
  );
  static final RegExp _digitalLinkGtinPattern = RegExp(r'/01/(\d{13,14})');
  static final RegExp _urlEan13Pattern = RegExp(r'(?<!\d)(\d{13})(?!\d)');
  static final RegExp _digitsOnlyPattern = RegExp(r'^\d{3,14}$');
  static final RegExp _spacesAndHyphensPattern = RegExp(r'[\s\-]+');

  /// Ham kamera veya kullanıcı girdisini analiz eder ve arama adaylarını üretir.
  static ParsedBarcodePayload parse(String raw) {
    final cleanedRaw = raw.replaceAll(_invisibleCharsPattern, '').trim();
    if (cleanedRaw.isEmpty || cleanedRaw.length < 3) {
      return ParsedBarcodePayload(
        rawValue: cleanedRaw,
        kind: BarcodePayloadKind.invalid,
      );
    }

    final strippedPrefix = cleanedRaw
        .replaceFirst(_symbologyPrefixPattern, '')
        .trim();

    // 1) Parantezli GS1 AI(01): "(01)0868012545676917270601"
    final parenMatch = _parenthesizedGtinPattern.firstMatch(strippedPrefix);
    if (parenMatch != null) {
      final gtin14 = parenMatch.group(1)!;
      final normalized = _normalizeGtin14(gtin14);
      return ParsedBarcodePayload(
        rawValue: cleanedRaw,
        kind: BarcodePayloadKind.gs1Gtin,
        primaryBarcode: normalized,
        lookupCandidates: _mergeCandidates([
          ...buildLookupCandidates(normalized),
          gtin14,
        ]),
      );
    }

    // 2) Ham GS1 DataMatrix/Code128: "010868012545676917270601..."
    final rawGs1Match = _rawGs1GtinPattern.firstMatch(strippedPrefix);
    if (rawGs1Match != null) {
      final gtin14 = rawGs1Match.group(1)!;
      final normalized = _normalizeGtin14(gtin14);
      return ParsedBarcodePayload(
        rawValue: cleanedRaw,
        kind: BarcodePayloadKind.gs1Gtin,
        primaryBarcode: normalized,
        lookupCandidates: _mergeCandidates([
          ...buildLookupCandidates(normalized),
          gtin14,
        ]),
      );
    }

    // 3) URL / GS1 Digital Link QR kodları
    if (_urlPrefixPattern.hasMatch(strippedPrefix)) {
      final dlMatch = _digitalLinkGtinPattern.firstMatch(strippedPrefix);
      if (dlMatch != null) {
        final rawGtin = dlMatch.group(1)!;
        final normalized = rawGtin.length == 14
            ? _normalizeGtin14(rawGtin)
            : rawGtin;
        return ParsedBarcodePayload(
          rawValue: cleanedRaw,
          kind: BarcodePayloadKind.urlBarcode,
          primaryBarcode: normalized,
          lookupCandidates: _mergeCandidates([
            ...buildLookupCandidates(normalized),
            rawGtin,
          ]),
        );
      }

      final eanMatch = _urlEan13Pattern.firstMatch(strippedPrefix);
      if (eanMatch != null) {
        final ean13 = eanMatch.group(1)!;
        return ParsedBarcodePayload(
          rawValue: cleanedRaw,
          kind: BarcodePayloadKind.urlBarcode,
          primaryBarcode: ean13,
          lookupCandidates: buildLookupCandidates(ean13),
        );
      }

      return ParsedBarcodePayload(
        rawValue: cleanedRaw,
        kind: BarcodePayloadKind.unsupportedQr,
      );
    }

    // 4) Standart sayısal perakende barkod (EAN-8, UPC-A, EAN-13, GTIN-14)
    final compactDigits = strippedPrefix
        .replaceAll('\u001D', '')
        .replaceAll(_spacesAndHyphensPattern, '');
    if (_digitsOnlyPattern.hasMatch(compactDigits)) {
      final isGtin14LeadingZero =
          compactDigits.length == 14 && compactDigits.startsWith('0');
      final primary = isGtin14LeadingZero
          ? compactDigits.substring(1)
          : compactDigits;
      return ParsedBarcodePayload(
        rawValue: cleanedRaw,
        kind: BarcodePayloadKind.retailBarcode,
        primaryBarcode: primary,
        lookupCandidates: _mergeCandidates([
          ...buildLookupCandidates(primary),
          compactDigits,
        ]),
      );
    }

    // 5) Barkod içermeyen düz metin / WIFI / kampanya QR kodu
    return ParsedBarcodePayload(
      rawValue: cleanedRaw,
      kind: BarcodePayloadKind.unsupportedQr,
    );
  }

  /// UPC-A (12) ↔ başında `0` bulunan EAN-13 (13) ve GTIN-14 adaylarını üretir.
  static List<String> buildLookupCandidates(String barcode) {
    final cleaned = barcode
        .replaceAll(_invisibleCharsPattern, '')
        .replaceAll('\u001D', '')
        .replaceAll(_spacesAndHyphensPattern, '')
        .trim();
    if (cleaned.isEmpty) return const <String>[];

    final candidates = <String>[];
    if (cleaned.length == 14 && cleaned.startsWith('0')) {
      final ean13 = cleaned.substring(1);
      candidates.add(ean13);
      if (ean13.startsWith('0')) {
        candidates.add(ean13.substring(1));
      }
      candidates.add(cleaned);
    } else if (cleaned.length == 12 && _digitsOnlyPattern.hasMatch(cleaned)) {
      candidates
        ..add(cleaned)
        ..add('0$cleaned');
    } else if (cleaned.length == 13 &&
        cleaned.startsWith('0') &&
        _digitsOnlyPattern.hasMatch(cleaned)) {
      candidates
        ..add(cleaned)
        ..add(cleaned.substring(1));
    } else {
      candidates.add(cleaned);
    }

    return _mergeCandidates(candidates);
  }

  static String _normalizeGtin14(String gtin14) {
    return (gtin14.length == 14 && gtin14.startsWith('0'))
        ? gtin14.substring(1)
        : gtin14;
  }

  static List<String> _mergeCandidates(List<String> rawCandidates) {
    final seen = <String>{};
    final result = <String>[];
    for (final candidate in rawCandidates) {
      final trimmed = candidate.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        result.add(trimmed);
      }
    }
    return result;
  }
}
