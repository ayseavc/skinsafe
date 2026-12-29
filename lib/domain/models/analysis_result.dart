import 'ingredient.dart';
import 'product.dart';

/// Ürünün kullanıcı cilt profiliyle genel uyumluluk kararı.
enum CompatibilityVerdict {
  uygun('Uygun'),
  dikkatliKullan('Dikkatli Kullan'),
  uygunDegil('Uygun Değil'),
  insufficientData('İçerik Verisi Eksik');

  const CompatibilityVerdict(this.labelTr);

  final String labelTr;

  static CompatibilityVerdict fromScore(int score) {
    if (score >= 75) return CompatibilityVerdict.uygun;
    if (score >= 50) return CompatibilityVerdict.dikkatliKullan;
    return CompatibilityVerdict.uygunDegil;
  }

  static CompatibilityVerdict fromKey(String? key) {
    return switch (key?.trim().toLowerCase()) {
      'uygun' => CompatibilityVerdict.uygun,
      'uygundegil' || 'uygun_degil' => CompatibilityVerdict.uygunDegil,
      'insufficientdata' ||
      'insufficient_data' => CompatibilityVerdict.insufficientData,
      _ => CompatibilityVerdict.dikkatliKullan,
    };
  }
}

/// Skor kırılımında tek bir içerik veya kuralın puan etkisini açıklar.
class ScoreBreakdownItem {
  const ScoreBreakdownItem({
    required this.ingredientName,
    required this.reasonTr,
    required this.delta,
    this.isAllergen = false,
  });

  final String ingredientName;
  final String reasonTr;
  final int delta;
  final bool isAllergen;
}

/// Bir ürünün kişiselleştirilmiş cilt analizi sonucu.
class AnalysisResult {
  const AnalysisResult({
    required this.product,
    required this.compatibilityScore,
    required this.verdict,
    required this.safeIngredients,
    required this.cautionIngredients,
    required this.riskyIngredients,
    required this.unknownIngredients,
    required this.allergyWarnings,
    required this.skinTypeFitScore,
    required this.sensitiveSkinFitScore,
    required this.summaryRecommendationTr,
    this.recognizedCount = 0,
    this.totalIngredientCount = 0,
    this.coverageRatio = 0.0,
    this.isLowCoverage = false,
    this.isInsufficientData = false,
    this.hasNoIngredients = false,
    this.scoreBreakdown = const <ScoreBreakdownItem>[],
    this.allergenMatchedUnknowns = const <String>[],
  });

  final Product product;
  final int compatibilityScore;
  final CompatibilityVerdict verdict;
  final List<Ingredient> safeIngredients;
  final List<Ingredient> cautionIngredients;
  final List<Ingredient> riskyIngredients;
  final List<String> unknownIngredients;
  final List<String> allergyWarnings;
  final int skinTypeFitScore;
  final int sensitiveSkinFitScore;
  final String summaryRecommendationTr;
  final int recognizedCount;
  final int totalIngredientCount;
  final double coverageRatio;
  final bool isLowCoverage;
  final bool isInsufficientData;
  final bool hasNoIngredients;
  final List<ScoreBreakdownItem> scoreBreakdown;
  final List<String> allergenMatchedUnknowns;

  /// Tanınan içerik yüzdesi (0–100).
  int get coveragePercent => (coverageRatio * 100).round();
}
