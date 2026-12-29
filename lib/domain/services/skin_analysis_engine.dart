import '../models/analysis_result.dart';
import '../models/ingredient.dart';
import '../models/product.dart';
import '../models/safety_level.dart';
import '../models/skin_type.dart';
import '../models/user_skin_profile.dart';
import 'inci_parser.dart';

/// Saf ve deterministik cilt uyumluluk skorlama motoru.
class SkinAnalysisEngine {
  const SkinAnalysisEngine({InciParser? parser})
    : _parser = parser ?? const InciParser();

  final InciParser _parser;

  static const Set<String> _sensitivityWeightedGroups = {
    'parfum',
    'alkol',
    'koruyucu',
    'esansiyel_yag',
    'sulfat',
  };

  /// Verilen ürün, sözlük ve kullanıcı profiline göre uyumluluk analizi üretir.
  AnalysisResult analyze({
    required Product product,
    required UserSkinProfile profile,
    required List<Ingredient> dictionary,
    InciDictionaryIndex? dictionaryIndex,
  }) {
    final parsedNames = product.rawIngredientsText.trim().isNotEmpty
        ? _parser.parse(product.rawIngredientsText)
        : product.ingredientNames;

    final matchResult = _parser.matchIngredients(
      parsedNames,
      dictionary,
      index: dictionaryIndex,
    );

    // Hiç geçerli içerik ayrıştırılamadıysa sahte "100 / Uygun" dönme.
    if (matchResult.matched.isEmpty && matchResult.unknown.isEmpty) {
      return AnalysisResult(
        product: product,
        compatibilityScore: 0,
        verdict: CompatibilityVerdict.uygunDegil,
        safeIngredients: const <Ingredient>[],
        cautionIngredients: const <Ingredient>[],
        riskyIngredients: const <Ingredient>[],
        unknownIngredients: const <String>[],
        allergyWarnings: const <String>[],
        skinTypeFitScore: 0,
        sensitiveSkinFitScore: 0,
        summaryRecommendationTr:
            'Analiz edilebilir geçerli bir içerik bulunamadı. '
            'Lütfen ürünün INCI içerik listesini kontrol ederek tekrar dene.',
      );
    }

    // Yalnızca sözlükte tanınmayan içerikler varsa nötr/dikkatli skor dön.
    if (matchResult.matched.isEmpty && matchResult.unknown.isNotEmpty) {
      return AnalysisResult(
        product: product,
        compatibilityScore: 50,
        verdict: CompatibilityVerdict.dikkatliKullan,
        safeIngredients: const <Ingredient>[],
        cautionIngredients: const <Ingredient>[],
        riskyIngredients: const <Ingredient>[],
        unknownIngredients: matchResult.unknown,
        allergyWarnings: const <String>[],
        skinTypeFitScore: 50,
        sensitiveSkinFitScore: 50,
        summaryRecommendationTr:
            'Listelenen ${matchResult.unknown.length} içerik sözlükte '
            'bulunamadığı için kesin bir güvenlik değerlendirmesi yapılamadı. '
            'Kullanmadan önce ürün etiketini incelemen ve yama testi yapman önerilir.',
      );
    }

    final normalizedAllergens = _normalizeAllergenSet(profile.allergens);
    final multiplier = profile.sensitivityLevel.penaltyMultiplier;

    var score = 100.0;
    var skinTypeFit = 100.0;
    var sensitiveFit = 100.0;
    var beneficialBonusTotal = 0.0;
    var hasAllergenHit = false;

    final safeList = <Ingredient>[];
    final cautionList = <Ingredient>[];
    final riskyList = <Ingredient>[];
    final allergyWarnings = <String>[];
    final beneficialNames = <String>[];

    for (final ingredient in matchResult.matched) {
      final groups = _normalizeAllergenSet(ingredient.allergenGroups);
      final matchedAllergens = groups.intersection(normalizedAllergens);
      final isSensitivityWeighted = groups
          .intersection(_sensitivityWeightedGroups)
          .isNotEmpty;

      var effectiveSafety = ingredient.baseSafety;

      // 1) Kullanıcı alerjen çarpışması
      if (matchedAllergens.isNotEmpty) {
        hasAllergenHit = true;
        effectiveSafety = SafetyLevel.risky;
        final allergyPenalty = isSensitivityWeighted ? 22.0 * multiplier : 20.0;
        score -= allergyPenalty;
        sensitiveFit -= 20.0;

        final groupLabels = matchedAllergens
            .map(allergenDisplayLabel)
            .join(', ');
        allergyWarnings.add(
          '${ingredient.turkishName} (${ingredient.inciName}) — profilindeki '
          '$groupLabels hassasiyetiyle eşleşti.',
        );
      } else {
        // 2) Temel güvenlik derecesi cezaları
        switch (ingredient.baseSafety) {
          case SafetyLevel.risky:
            final penalty = isSensitivityWeighted ? 18.0 * multiplier : 18.0;
            score -= penalty;
            sensitiveFit -= isSensitivityWeighted ? 18.0 : 10.0;
          case SafetyLevel.caution:
            final penalty = isSensitivityWeighted ? 7.0 * multiplier : 7.0;
            score -= penalty;
            if (isSensitivityWeighted) {
              sensitiveFit -= 10.0 * multiplier;
            }
          case SafetyLevel.safe:
            break;
        }
      }

      // 3) Cilt tipine göre kaçınılması gereken içerikler
      final isAvoidForSkin = ingredient.avoidFor.contains(profile.skinType);
      if (isAvoidForSkin) {
        score -= 10.0;
        skinTypeFit -= 14.0;
        if (effectiveSafety == SafetyLevel.safe) {
          effectiveSafety = SafetyLevel.caution;
        }
      }

      // 4) Yağlı ve akneli ciltlerde komedojenik kontrol
      final isComedogenicRisk =
          (profile.skinType == SkinType.acneProne ||
              profile.skinType == SkinType.oily) &&
          ingredient.comedogenicRating >= 3;
      if (isComedogenicRisk) {
        final comedogenicPenalty = ingredient.comedogenicRating >= 4
            ? 12.0
            : 8.0;
        score -= comedogenicPenalty;
        skinTypeFit -= comedogenicPenalty + 4.0;
        if (effectiveSafety == SafetyLevel.safe) {
          effectiveSafety = SafetyLevel.caution;
        }
      }

      // 5) Hassas cilt profili için ek hassasiyet kesintisi
      if (profile.skinType == SkinType.sensitive &&
          isSensitivityWeighted &&
          matchedAllergens.isEmpty) {
        score -= 5.0;
        sensitiveFit -= 8.0;
      }

      // 6) Faydalı aktif içerik bonusu (alerjen veya avoidFor değilse)
      final isBeneficial =
          ingredient.beneficialFor.contains(profile.skinType) &&
          matchedAllergens.isEmpty &&
          !isAvoidForSkin;
      if (isBeneficial) {
        if (beneficialBonusTotal < 10.0) {
          final bonus = (beneficialBonusTotal + 2.5 <= 10.0)
              ? 2.5
              : (10.0 - beneficialBonusTotal);
          score += bonus;
          beneficialBonusTotal += bonus;
        }
        skinTypeFit += 3.0;
        if (beneficialNames.length < 2) {
          beneficialNames.add(ingredient.turkishName);
        }
      }

      switch (effectiveSafety) {
        case SafetyLevel.safe:
          safeList.add(ingredient);
        case SafetyLevel.caution:
          cautionList.add(ingredient);
        case SafetyLevel.risky:
          riskyList.add(ingredient);
      }
    }

    // Alerjen içeren ürün hiçbir koşulda "Uygun" skor bandına çıkamaz.
    if (hasAllergenHit && score > 65.0) {
      score = 65.0;
    }

    final finalScore = score.round().clamp(0, 100);
    final finalSkinTypeFit = skinTypeFit.round().clamp(0, 100);
    final finalSensitiveFit = sensitiveFit.round().clamp(0, 100);
    final verdict = CompatibilityVerdict.fromScore(finalScore);

    final summary = _buildSummaryRecommendation(
      profile: profile,
      verdict: verdict,
      riskyCount: riskyList.length,
      cautionCount: cautionList.length,
      unknownCount: matchResult.unknown.length,
      allergyWarnings: allergyWarnings,
      beneficialNames: beneficialNames,
    );

    return AnalysisResult(
      product: product,
      compatibilityScore: finalScore,
      verdict: verdict,
      safeIngredients: safeList,
      cautionIngredients: cautionList,
      riskyIngredients: riskyList,
      unknownIngredients: matchResult.unknown,
      allergyWarnings: allergyWarnings,
      skinTypeFitScore: finalSkinTypeFit,
      sensitiveSkinFitScore: finalSensitiveFit,
      summaryRecommendationTr: summary,
    );
  }

  /// Verilen içerik maddesinin kullanıcı profilindeki alerjenlerle çakışan
  /// okunabilir Türkçe grup etiketlerini döner.
  List<String> matchedAllergenLabels(
    Ingredient ingredient,
    UserSkinProfile profile,
  ) {
    final profileAllergens = _normalizeAllergenSet(profile.allergens);
    if (profileAllergens.isEmpty || ingredient.allergenGroups.isEmpty) {
      return const <String>[];
    }
    final groups = _normalizeAllergenSet(ingredient.allergenGroups);
    final hits = groups.intersection(profileAllergens);
    return hits.map(allergenDisplayLabel).toList();
  }

  Set<String> _normalizeAllergenSet(List<String> items) {
    final normalized = <String>{};
    for (final raw in items) {
      final token = normalizeAllergenKey(raw);
      if (token.isNotEmpty) {
        normalized.add(token);
      }
    }
    return normalized;
  }

  /// Alerjen anahtarını Türkçe/İngilizce ve aksan farklarından bağımsız normalize eder.
  String normalizeAllergenKey(String input) {
    final key = _parser.foldDiacritics(input).replaceAll(' ', '_');
    return switch (key) {
      'parfum' || 'fragrance' || 'koku' => 'parfum',
      'alkol' || 'alcohol' || 'alcohol_denat' || 'ethanol' => 'alkol',
      'paraben' || 'parabens' || 'parabenler' => 'paraben',
      'sulfat' || 'sulfate' || 'sulfates' || 'sls' || 'sles' => 'sulfat',
      'silikon' || 'silicone' || 'silicones' => 'silikon',
      'esansiyel_yag' ||
      'essential_oil' ||
      'essential_oils' ||
      'ucucu_yag' => 'esansiyel_yag',
      'retinoid' || 'retinol' || 'retinoids' => 'retinoid',
      'koruyucu' || 'preservative' || 'preservatives' => 'koruyucu',
      'formaldehit' || 'formaldehyde' => 'formaldehit',
      _ => key,
    };
  }

  /// Normalize edilmiş alerjen grubu anahtarının Türkçe görünen etiketini döner.
  String allergenDisplayLabel(String normalizedKey) {
    return switch (normalizeAllergenKey(normalizedKey)) {
      'parfum' => 'parfüm',
      'alkol' => 'alkol',
      'paraben' => 'paraben',
      'sulfat' => 'sülfat',
      'silikon' => 'silikon',
      'esansiyel_yag' => 'esansiyel yağ',
      'retinoid' => 'retinoid',
      'koruyucu' => 'koruyucu',
      'formaldehit' => 'formaldehit',
      _ => normalizedKey.replaceAll('_', ' '),
    };
  }

  String _buildSummaryRecommendation({
    required UserSkinProfile profile,
    required CompatibilityVerdict verdict,
    required int riskyCount,
    required int cautionCount,
    required int unknownCount,
    required List<String> allergyWarnings,
    required List<String> beneficialNames,
  }) {
    final skinLabel = profile.skinType.labelTr.toLowerCase();
    final unknownNote = unknownCount > 0
        ? ' Ayrıca $unknownCount içerik henüz sözlükte yer almadığından '
              'etiketi kontrol etmen önerilir.'
        : '';

    if (allergyWarnings.isNotEmpty) {
      return 'Profilinde işaretlediğin alerjenlerle eşleşen '
          '${allergyWarnings.length} içerik tespit edildi; $skinLabel cildin '
          'için bu ürünü kullanmadan önce alternatiflere yönelmen önerilir. '
          'Kullanman gerekirse bilek içi yama testi yap.$unknownNote';
    }

    if (verdict == CompatibilityVerdict.uygun) {
      if (beneficialNames.isNotEmpty) {
        final joined = beneficialNames.join(' ve ');
        return 'Bu ürün $skinLabel cildinle yüksek uyum gösteriyor; '
            '$joined gibi destekleyici içerikler öne çıkıyor. '
            'Günlük rutininde güvenle değerlendirebilirsin.$unknownNote';
      }
      return 'Bu ürün $skinLabel cilt profilin için dengeli ve güvenli '
          'bir içerik yapısına sahip. Rutinine rahatlıkla ekleyebilirsin.'
          '$unknownNote';
    }

    if (verdict == CompatibilityVerdict.dikkatliKullan) {
      return '$skinLabel cildin için dikkat gerektiren '
          '${cautionCount + riskyCount} bileşen içeriyor. '
          'Düzenli kullanımdan önce küçük bir bölgede yama testi yapman '
          've tepkiyi gözlemlemen önerilir.$unknownNote';
    }

    return '$skinLabel cilt profilin için yüksek risk taşıyan $riskyCount '
        've dikkat gerektiren $cautionCount içerik bulundu. '
        'Tahriş veya hassasiyet riskini azaltmak adına daha sade içerikli '
        'bir alternatif tercih etmen daha güvenli olacaktır.$unknownNote';
  }
}
