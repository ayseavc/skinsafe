/// Takip edilen ürünün son kullanma durumu.
enum ExpiryStatus {
  safe('Güvenli'),
  expiringSoon('Yaklaşıyor'),
  expired('Süresi Doldu');

  const ExpiryStatus(this.labelTr);

  final String labelTr;
}

/// Kullanıcının takviminde takip ettiği açılmış/aktif ürün.
class TrackedProduct {
  const TrackedProduct({
    required this.id,
    required this.barcode,
    required this.productName,
    required this.brand,
    required this.category,
    required this.openedAt,
    this.paoMonths,
    required this.expiryDate,
    this.notes,
  });

  final String id;
  final String barcode;
  final String productName;
  final String brand;
  final String category;
  final DateTime openedAt;
  final int? paoMonths;
  final DateTime expiryDate;
  final String? notes;

  /// Açılış tarihi ve PAO ay sayısına göre tahmini son kullanma tarihi üretir.
  static DateTime calculateExpiryFromPao(DateTime openedAt, int paoMonths) {
    final totalMonths = openedAt.month - 1 + paoMonths;
    final targetYear = openedAt.year + (totalMonths ~/ 12);
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay = openedAt.day > lastDayOfMonth
        ? lastDayOfMonth
        : openedAt.day;
    return DateTime(targetYear, targetMonth, targetDay);
  }

  /// Son kullanma tarihine kalan süreyi döner.
  Duration remainingDuration({DateTime? now}) {
    final reference = now ?? DateTime.now();
    return expiryDate.difference(reference);
  }

  /// Kalan tam gün sayısı (geçtiyse negatif olabilir).
  int remainingDays({DateTime? now}) {
    final diff = remainingDuration(now: now);
    if (diff.isNegative) {
      return diff.inDays == 0 ? -1 : diff.inDays;
    }
    return diff.inDays;
  }

  /// Kalan tam saat sayısı (geçtiyse negatif olabilir).
  int remainingHours({DateTime? now}) {
    return remainingDuration(now: now).inHours;
  }

  /// 30 gün ve altında `expiringSoon`, geçmişse `expired`, aksi halde `safe`.
  ExpiryStatus status({DateTime? now, int warningThresholdDays = 30}) {
    final diff = remainingDuration(now: now);
    if (diff.isNegative) {
      return ExpiryStatus.expired;
    }
    if (diff.inDays <= warningThresholdDays) {
      return ExpiryStatus.expiringSoon;
    }
    return ExpiryStatus.safe;
  }

  TrackedProduct copyWith({
    String? id,
    String? barcode,
    String? productName,
    String? brand,
    String? category,
    DateTime? openedAt,
    int? paoMonths,
    DateTime? expiryDate,
    String? notes,
  }) {
    return TrackedProduct(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      productName: productName ?? this.productName,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      openedAt: openedAt ?? this.openedAt,
      paoMonths: paoMonths ?? this.paoMonths,
      expiryDate: expiryDate ?? this.expiryDate,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'barcode': barcode,
    'productName': productName,
    'brand': brand,
    'category': category,
    'openedAt': openedAt.toIso8601String(),
    'paoMonths': paoMonths,
    'expiryDate': expiryDate.toIso8601String(),
    'notes': notes,
  };

  factory TrackedProduct.fromJson(Map<String, dynamic> json) {
    return TrackedProduct(
      id: json['id'] as String,
      barcode: json['barcode'] as String? ?? '',
      productName: json['productName'] as String,
      brand: json['brand'] as String? ?? '',
      category: json['category'] as String? ?? '',
      openedAt: DateTime.parse(json['openedAt'] as String),
      paoMonths: (json['paoMonths'] as num?)?.toInt(),
      expiryDate: DateTime.parse(json['expiryDate'] as String),
      notes: json['notes'] as String?,
    );
  }
}
