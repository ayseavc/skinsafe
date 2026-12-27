import 'ingredient.dart';
import 'product.dart';

/// Ürünün kullanıcı cilt profiliyle genel uyumluluk kararı.
enum CompatibilityVerdict {
  uygun('Uygun'),
  dikkatliKullan('Dikkatli Kullan'),
  uygunDegil('Uygun Değil');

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
      _ => CompatibilityVerdict.dikkatliKullan,
    };
  }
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
}
