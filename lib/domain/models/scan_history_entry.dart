import 'analysis_result.dart';

/// Tarama geçmişi kaydı.
class ScanHistoryEntry {
  const ScanHistoryEntry({
    required this.id,
    required this.barcode,
    required this.productName,
    required this.brand,
    required this.compatibilityScore,
    required this.verdict,
    required this.scannedAt,
    this.cacheKey,
  });

  final String id;
  final String barcode;
  final String productName;
  final String brand;
  final int compatibilityScore;
  final CompatibilityVerdict verdict;
  final DateTime scannedAt;
  final String? cacheKey;

  Map<String, dynamic> toJson() => {
    'id': id,
    'barcode': barcode,
    'productName': productName,
    'brand': brand,
    'compatibilityScore': compatibilityScore,
    'verdict': verdict.name,
    'scannedAt': scannedAt.toIso8601String(),
    if (cacheKey != null) 'cacheKey': cacheKey,
  };

  factory ScanHistoryEntry.fromJson(Map<String, dynamic> json) {
    return ScanHistoryEntry(
      id: json['id'] as String,
      barcode: json['barcode'] as String? ?? '',
      productName: json['productName'] as String,
      brand: json['brand'] as String? ?? '',
      compatibilityScore: (json['compatibilityScore'] as num).toInt(),
      verdict: CompatibilityVerdict.fromKey(json['verdict'] as String?),
      scannedAt: DateTime.parse(json['scannedAt'] as String),
      cacheKey: json['cacheKey'] as String?,
    );
  }
}
