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

  static final RegExp _separatorReplacePattern = RegExp(
    r'[-_/()\[\],.:;+*•·●▪|]+',
  );
  static final RegExp _multiSpacePattern = RegExp(r'\s+');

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

    final recognizedCount = matchResult.matched.length;
    final totalIngredientCount = recognizedCount + matchResult.unknown.length;
    final coverageRatio = totalIngredientCount == 0
        ? 0.0
        : recognizedCount / totalIngredientCount;
    final isLowCoverage = totalIngredientCount > 0 && coverageRatio < 0.5;
    final coveragePercent = (coverageRatio * 100).round();

    // Hiç geçerli içerik ayrıştırılamadıysa nötr "İçerik Verisi Eksik" dön.
    if (totalIngredientCount == 0) {
      return AnalysisResult(
        product: product,
        compatibilityScore: 0,
        verdict: CompatibilityVerdict.insufficientData,
        safeIngredients: const <Ingredient>[],
        cautionIngredients: const <Ingredient>[],
        riskyIngredients: const <Ingredient>[],
        unknownIngredients: const <String>[],
        allergyWarnings: const <String>[],
        skinTypeFitScore: 0,
        sensitiveSkinFitScore: 0,
        recognizedCount: 0,
        totalIngredientCount: 0,
        coverageRatio: 0.0,
        isLowCoverage: false,
        isInsufficientData: true,
        hasNoIngredients: true,
        scoreBreakdown: const <ScoreBreakdownItem>[],
        allergenMatchedUnknowns: const <String>[],
        summaryRecommendationTr:
            'Bu ürün için analiz edilebilir geçerli bir içerik bulunamadı. '
            'İçerik listesini ürün ambalajından manuel girerek analiz edebilirsin.',
      );
    }

    final profileAllergens = _buildProfileAllergens(profile.allergens);
    final normalizedAllergens = profileAllergens
        .map((entry) => entry.normalizedKey)
        .toSet();
    final multiplier = profile.sensitivityLevel.penaltyMultiplier;

    final allergyWarnings = <String>[];
    final allergenMatchedUnknowns = <String>[];
    final scoreBreakdown = <ScoreBreakdownItem>[];

    // Yalnızca sözlükte tanınmayan içerikler varsa nötr/dikkatli başlangıç skoru
    // uygula; ancak özel/standart alerjen eşleşmelerini yine de tam cezalandır.
    if (recognizedCount == 0 && matchResult.unknown.isNotEmpty) {
      var score = 50.0;
      var sensitiveFit = 50.0;
      var hasAllergenHit = false;

      scoreBreakdown.add(
        ScoreBreakdownItem(
          ingredientName: 'Bilinmeyen içerikler',
          reasonTr:
              '${matchResult.unknown.length} içerik sözlükte bulunamadığı için '
              'temel skor temkinli başlatıldı',
          delta: -50,
        ),
      );

      for (final rawToken in matchResult.unknown) {
        final matchedLabels = _matchAllergensInUnknownToken(
          rawToken,
          profileAllergens,
        );
        if (matchedLabels.isNotEmpty) {
          hasAllergenHit = true;
          allergenMatchedUnknowns.add(rawToken);
          final isSensitivityWeighted = _hasSensitivityWeightedKey(
            matchedLabels.keys,
          );
          final penalty = isSensitivityWeighted ? 22.0 * multiplier : 20.0;
          score -= penalty;
          sensitiveFit -= 20.0;

          final joinedLabels = matchedLabels.values.join(', ');
          allergyWarnings.add(
            '$rawToken — profilindeki $joinedLabels hassasiyetiyle eşleşti.',
          );
          scoreBreakdown.add(
            ScoreBreakdownItem(
              ingredientName: rawToken,
              reasonTr:
                  'Profilindeki $joinedLabels alerjeniyle eşleşti (sözlük dışı)',
              delta: -penalty.round(),
              isAllergen: true,
            ),
          );
        }
      }

      final finalScore = score.round().clamp(0, 100);
      final finalSensitiveFit = sensitiveFit.round().clamp(0, 100);
      final verdict = hasAllergenHit
          ? CompatibilityVerdict.fromScore(finalScore)
          : CompatibilityVerdict.dikkatliKullan;

      final summary = hasAllergenHit
          ? 'Sözlükte tanınmayan içerikler arasında profilindeki alerjenlerle '
                'eşleşen ${allergenMatchedUnknowns.length} madde tespit edildi. '
                'Bu ürünü kullanmadan önce etiketi dikkatle kontrol etmen önerilir.'
          : 'Listelenen ${matchResult.unknown.length} içerik sözlükte '
                'bulunamadığı için kesin bir güvenlik değerlendirmesi yapılamadı. '
                'Kullanmadan önce ürün etiketini incelemen ve yama testi yapman önerilir.';

      return AnalysisResult(
        product: product,
        compatibilityScore: finalScore,
        verdict: verdict,
        safeIngredients: const <Ingredient>[],
        cautionIngredients: const <Ingredient>[],
        riskyIngredients: const <Ingredient>[],
        unknownIngredients: matchResult.unknown,
        allergyWarnings: allergyWarnings,
        skinTypeFitScore: 50,
        sensitiveSkinFitScore: finalSensitiveFit,
        recognizedCount: 0,
        totalIngredientCount: totalIngredientCount,
        coverageRatio: 0.0,
        isLowCoverage: true,
        isInsufficientData: true,
        hasNoIngredients: false,
        scoreBreakdown: scoreBreakdown,
        allergenMatchedUnknowns: allergenMatchedUnknowns,
        summaryRecommendationTr: summary,
      );
    }

    var score = 100.0;
    var skinTypeFit = 100.0;
    var sensitiveFit = 100.0;
    var beneficialBonusTotal = 0.0;
    var hasAllergenHit = false;

    final safeList = <Ingredient>[];
    final cautionList = <Ingredient>[];
    final riskyList = <Ingredient>[];
    final beneficialNames = <String>[];

    for (final ingredient in matchResult.matched) {
      final position = matchResult.matchedPositions[ingredient.id];
      final posWeight = _positionWeight(position);
      final groups = _normalizeAllergenSet(ingredient.allergenGroups);
      final matchedAllergenMap = _matchAllergensInIngredient(
        ingredient,
        groups,
        normalizedAllergens,
        profileAllergens,
      );
      final isSensitivityWeighted = groups
          .intersection(_sensitivityWeightedGroups)
          .isNotEmpty;

      var effectiveSafety = ingredient.baseSafety;

      // 1) Kullanıcı alerjen çarpışması (sıradan bağımsız her zaman tam ceza!)
      if (matchedAllergenMap.isNotEmpty) {
        hasAllergenHit = true;
        effectiveSafety = SafetyLevel.risky;
        final allergyPenalty = isSensitivityWeighted ? 22.0 * multiplier : 20.0;
        score -= allergyPenalty;
        sensitiveFit -= 20.0;

        final groupLabels = matchedAllergenMap.values.join(', ');
        allergyWarnings.add(
          '${ingredient.turkishName} (${ingredient.inciName}) — profilindeki '
          '$groupLabels hassasiyetiyle eşleşti.',
        );
        scoreBreakdown.add(
          ScoreBreakdownItem(
            ingredientName: ingredient.turkishName,
            reasonTr: 'Profilindeki $groupLabels alerjeniyle eşleşti',
            delta: -allergyPenalty.round(),
            isAllergen: true,
          ),
        );
      } else {
        // 2) Temel güvenlik derecesi cezaları (INCI sıra ağırlıklı)
        switch (ingredient.baseSafety) {
          case SafetyLevel.risky:
            final basePenalty = isSensitivityWeighted
                ? 18.0 * multiplier
                : 18.0;
            final penalty = basePenalty * posWeight;
            score -= penalty;
            sensitiveFit -= (isSensitivityWeighted ? 18.0 : 10.0) * posWeight;
            scoreBreakdown.add(
              ScoreBreakdownItem(
                ingredientName: ingredient.turkishName,
                reasonTr: _positionReason('Riskli içerik', position),
                delta: -penalty.round(),
              ),
            );
          case SafetyLevel.caution:
            final basePenalty = isSensitivityWeighted ? 7.0 * multiplier : 7.0;
            final penalty = basePenalty * posWeight;
            score -= penalty;
            if (isSensitivityWeighted) {
              sensitiveFit -= 10.0 * multiplier * posWeight;
            }
            scoreBreakdown.add(
              ScoreBreakdownItem(
                ingredientName: ingredient.turkishName,
                reasonTr: _positionReason('Dikkat gerektiren içerik', position),
                delta: -penalty.round(),
              ),
            );
          case SafetyLevel.safe:
            break;
        }
      }

      // 3) Cilt tipine göre kaçınılması gereken içerikler
      final isAvoidForSkin = ingredient.avoidFor.contains(profile.skinType);
      if (isAvoidForSkin) {
        final penalty = 10.0 * posWeight;
        score -= penalty;
        skinTypeFit -= 14.0 * posWeight;
        if (effectiveSafety == SafetyLevel.safe) {
          effectiveSafety = SafetyLevel.caution;
        }
        scoreBreakdown.add(
          ScoreBreakdownItem(
            ingredientName: ingredient.turkishName,
            reasonTr: _positionReason(
              '${profile.skinType.labelTr} cilt için kaçınılmalı',
              position,
            ),
            delta: -penalty.round(),
          ),
        );
      }

      // 4) Yağlı ve akneli ciltlerde komedojenik kontrol
      final isComedogenicRisk =
          (profile.skinType == SkinType.acneProne ||
              profile.skinType == SkinType.oily) &&
          ingredient.comedogenicRating >= 3;
      if (isComedogenicRisk) {
        final baseComedogenicPenalty = ingredient.comedogenicRating >= 4
            ? 12.0
            : 8.0;
        final comedogenicPenalty = baseComedogenicPenalty * posWeight;
        score -= comedogenicPenalty;
        skinTypeFit -= comedogenicPenalty + 4.0 * posWeight;
        if (effectiveSafety == SafetyLevel.safe) {
          effectiveSafety = SafetyLevel.caution;
        }
        scoreBreakdown.add(
          ScoreBreakdownItem(
            ingredientName: ingredient.turkishName,
            reasonTr: _positionReason(
              'Komedojenik risk (${ingredient.comedogenicRating}/5)',
              position,
            ),
            delta: -comedogenicPenalty.round(),
          ),
        );
      }

      // 5) Hassas cilt profili için ek hassasiyet kesintisi
      if (profile.skinType == SkinType.sensitive &&
          isSensitivityWeighted &&
          matchedAllergenMap.isEmpty) {
        final penalty = 5.0 * posWeight;
        score -= penalty;
        sensitiveFit -= 8.0 * posWeight;
        scoreBreakdown.add(
          ScoreBreakdownItem(
            ingredientName: ingredient.turkishName,
            reasonTr: _positionReason('Hassas cilt ek kesintisi', position),
            delta: -penalty.round(),
          ),
        );
      }

      // 6) Faydalı aktif içerik bonusu (alerjen veya avoidFor değilse)
      final isBeneficial =
          ingredient.beneficialFor.contains(profile.skinType) &&
          matchedAllergenMap.isEmpty &&
          !isAvoidForSkin;
      if (isBeneficial) {
        if (beneficialBonusTotal < 10.0) {
          final desiredBonus = 2.5 * posWeight;
          final bonus = (beneficialBonusTotal + desiredBonus <= 10.0)
              ? desiredBonus
              : (10.0 - beneficialBonusTotal);
          score += bonus;
          beneficialBonusTotal += bonus;
          if (bonus.round() > 0) {
            scoreBreakdown.add(
              ScoreBreakdownItem(
                ingredientName: ingredient.turkishName,
                reasonTr: _positionReason(
                  '${profile.skinType.labelTr} cilt için faydalı aktif',
                  position,
                ),
                delta: bonus.round(),
              ),
            );
          }
        }
        skinTypeFit += 3.0 * posWeight;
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

    // 7) Sözlükte olmayan ham INCI token'larında özel ve standart alerjen taraması
    for (final rawToken in matchResult.unknown) {
      final matchedLabels = _matchAllergensInUnknownToken(
        rawToken,
        profileAllergens,
      );
      if (matchedLabels.isNotEmpty) {
        hasAllergenHit = true;
        allergenMatchedUnknowns.add(rawToken);
        final isSensitivityWeighted = _hasSensitivityWeightedKey(
          matchedLabels.keys,
        );
        final allergyPenalty = isSensitivityWeighted ? 22.0 * multiplier : 20.0;
        score -= allergyPenalty;
        sensitiveFit -= 20.0;

        final joinedLabels = matchedLabels.values.join(', ');
        allergyWarnings.add(
          '$rawToken — profilindeki $joinedLabels hassasiyetiyle eşleşti.',
        );
        scoreBreakdown.add(
          ScoreBreakdownItem(
            ingredientName: rawToken,
            reasonTr:
                'Profilindeki $joinedLabels alerjeniyle eşleşti (sözlük dışı)',
            delta: -allergyPenalty.round(),
            isAllergen: true,
          ),
        );
      }
    }

    // Düşük kapsam (< %50 tanınan içerik) durumunda skor "Uygun" bandına çıkamaz.
    if (isLowCoverage && score > 69.0) {
      final drop = score - 69.0;
      score = 69.0;
      scoreBreakdown.add(
        ScoreBreakdownItem(
          ingredientName: 'Kısmi İçerik Kapsamı',
          reasonTr:
              'İçeriklerin yalnızca %$coveragePercent kadarı tanındığı için '
              'skor üst sınıra çekildi',
          delta: -drop.round(),
        ),
      );
    }

    // Alerjen içeren ürün hiçbir koşulda "Uygun" skor bandına çıkamaz.
    if (hasAllergenHit && score > 65.0) {
      final drop = score - 65.0;
      score = 65.0;
      scoreBreakdown.add(
        ScoreBreakdownItem(
          ingredientName: 'Alerjen Üst Sınırı',
          reasonTr: 'Profilindeki alerjen eşleşmesi nedeniyle skor sınırlandı',
          delta: -drop.round(),
          isAllergen: true,
        ),
      );
    }

    final finalScore = score.round().clamp(0, 100);
    final finalSkinTypeFit = skinTypeFit.round().clamp(0, 100);
    final finalSensitiveFit = sensitiveFit.round().clamp(0, 100);
    final verdict = CompatibilityVerdict.fromScore(finalScore);

    final summary = _buildSummaryRecommendation(
      profile: profile,
      verdict: verdict,
      riskyCount: riskyList.length + allergenMatchedUnknowns.length,
      cautionCount: cautionList.length,
      unknownCount: matchResult.unknown.length,
      coveragePercent: coveragePercent,
      isLowCoverage: isLowCoverage,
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
      recognizedCount: recognizedCount,
      totalIngredientCount: totalIngredientCount,
      coverageRatio: coverageRatio,
      isLowCoverage: isLowCoverage,
      isInsufficientData: false,
      hasNoIngredients: false,
      scoreBreakdown: scoreBreakdown,
      allergenMatchedUnknowns: allergenMatchedUnknowns,
    );
  }

  /// Verilen içerik maddesinin kullanıcı profilindeki alerjenlerle çakışan
  /// okunabilir Türkçe grup/özel alerjen etiketlerini döner.
  List<String> matchedAllergenLabels(
    Ingredient ingredient,
    UserSkinProfile profile,
  ) {
    final profileAllergens = _buildProfileAllergens(profile.allergens);
    if (profileAllergens.isEmpty) return const <String>[];
    final normalizedAllergens = profileAllergens
        .map((e) => e.normalizedKey)
        .toSet();
    final groups = _normalizeAllergenSet(ingredient.allergenGroups);
    return _matchAllergensInIngredient(
      ingredient,
      groups,
      normalizedAllergens,
      profileAllergens,
    ).values.toList();
  }

  double _positionWeight(int? index) {
    if (index == null) return 1.0;
    if (index < 5) return 1.25;
    if (index < 15) return 1.0;
    return 0.75;
  }

  String _positionReason(String baseReason, int? position) {
    if (position == null) return baseReason;
    final rank = position + 1;
    if (position < 5) return '$baseReason (INCI #$rank, yüksek konsantrasyon)';
    if (position >= 15) return '$baseReason (INCI #$rank, düşük konsantrasyon)';
    return '$baseReason (INCI #$rank)';
  }

  List<_ProfileAllergenEntry> _buildProfileAllergens(List<String> items) {
    final entries = <_ProfileAllergenEntry>[];
    final seenKeys = <String>{};
    for (final raw in items) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final normalizedKey = normalizeAllergenKey(trimmed);
      final foldedPhrase = _normalizePhrase(trimmed);
      if (normalizedKey.isEmpty && foldedPhrase.isEmpty) continue;
      final dedupeKey = normalizedKey.isNotEmpty ? normalizedKey : foldedPhrase;
      if (!seenKeys.add(dedupeKey)) continue;
      final isStandard = _isStandardAllergenKey(normalizedKey);
      final label = isStandard ? allergenDisplayLabel(normalizedKey) : trimmed;
      entries.add(
        _ProfileAllergenEntry(
          rawLabel: label,
          normalizedKey: normalizedKey,
          foldedPhrase: foldedPhrase,
        ),
      );
    }
    return entries;
  }

  bool _isStandardAllergenKey(String key) {
    return switch (key) {
      'parfum' ||
      'alkol' ||
      'paraben' ||
      'sulfat' ||
      'silikon' ||
      'esansiyel_yag' ||
      'retinoid' ||
      'koruyucu' ||
      'formaldehit' => true,
      _ => false,
    };
  }

  bool _hasSensitivityWeightedKey(Iterable<String> keys) {
    return keys.any(_sensitivityWeightedGroups.contains);
  }

  Map<String, String> _matchAllergensInIngredient(
    Ingredient ingredient,
    Set<String> ingredientGroups,
    Set<String> normalizedProfileKeys,
    List<_ProfileAllergenEntry> profileAllergens,
  ) {
    final matches = <String, String>{};
    for (final group in ingredientGroups.intersection(normalizedProfileKeys)) {
      matches[group] = allergenDisplayLabel(group);
    }

    final textCandidates = <String>[
      ingredient.inciName,
      ingredient.turkishName,
      ...ingredient.aliases,
    ];

    for (final entry in profileAllergens) {
      if (matches.containsKey(entry.normalizedKey)) continue;
      if (textCandidates.any(
        (candidate) => _matchesAllergenPhrase(candidate, entry.foldedPhrase),
      )) {
        matches[entry.normalizedKey] = entry.rawLabel;
      }
    }
    return matches;
  }

  Map<String, String> _matchAllergensInUnknownToken(
    String rawToken,
    List<_ProfileAllergenEntry> profileAllergens,
  ) {
    final matches = <String, String>{};
    for (final entry in profileAllergens) {
      final phrases = _searchPhrasesForEntry(entry);
      if (phrases.any((phrase) => _matchesAllergenPhrase(rawToken, phrase))) {
        matches[entry.normalizedKey] = entry.rawLabel;
      }
    }
    return matches;
  }

  List<String> _searchPhrasesForEntry(_ProfileAllergenEntry entry) {
    final phrases = <String>{
      if (entry.foldedPhrase.length >= 2) entry.foldedPhrase,
    };
    switch (entry.normalizedKey) {
      case 'parfum':
        phrases.addAll(['parfum', 'fragrance', 'koku', 'aroma']);
      case 'alkol':
        phrases.addAll(['alcohol', 'alkol', 'ethanol']);
      case 'paraben':
        phrases.addAll(['paraben', 'parabens']);
      case 'sulfat':
        phrases.addAll(['sulfate', 'sulfat', 'sls', 'sles']);
      case 'silikon':
        phrases.addAll(['silicone', 'silikon', 'dimethicone']);
      case 'esansiyel_yag':
        phrases.addAll(['essential oil', 'esansiyel yag', 'ucucu yag']);
      case 'retinoid':
        phrases.addAll(['retinol', 'retinoid', 'retinal']);
      case 'formaldehit':
        phrases.addAll(['formaldehyde', 'formaldehit']);
    }
    return phrases.toList();
  }

  String _normalizePhrase(String input) {
    return _parser
        .foldDiacritics(input)
        .replaceAll(_separatorReplacePattern, ' ')
        .replaceAll(_multiSpacePattern, ' ')
        .trim();
  }

  bool _matchesAllergenPhrase(String text, String foldedAllergen) {
    final needle = _normalizePhrase(foldedAllergen);
    if (needle.length < 2) return false;
    final haystack = _normalizePhrase(text);
    if (haystack.isEmpty) return false;
    return RegExp('(?:^|\\s)${RegExp.escape(needle)}(?:\$|\\s)')
        .hasMatch(haystack);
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
    required int coveragePercent,
    required bool isLowCoverage,
    required List<String> allergyWarnings,
    required List<String> beneficialNames,
  }) {
    final skinLabel = profile.skinType.labelTr.toLowerCase();
    final lowCoveragePrefix = isLowCoverage
        ? 'İçeriklerin yalnızca %$coveragePercent kadarı tanındığı için bu '
              'rapor kısmi bir analizdir. '
        : '';
    final unknownNote = unknownCount > 0
        ? ' Ayrıca $unknownCount içerik henüz sözlükte yer almadığından '
              'etiketi kontrol etmen önerilir.'
        : '';

    if (allergyWarnings.isNotEmpty) {
      return '${lowCoveragePrefix}Profilinde işaretlediğin alerjenlerle eşleşen '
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
      return '$lowCoveragePrefix$skinLabel cildin için dikkat gerektiren '
          '${cautionCount + riskyCount} bileşen içeriyor. '
          'Düzenli kullanımdan önce küçük bir bölgede yama testi yapman '
          've tepkiyi gözlemlemen önerilir.$unknownNote';
    }

    return '$lowCoveragePrefix$skinLabel cilt profilin için yüksek risk taşıyan '
        '$riskyCount ve dikkat gerektiren $cautionCount içerik bulundu. '
        'Tahriş veya hassasiyet riskini azaltmak adına daha sade içerikli '
        'bir alternatif tercih etmen daha güvenli olacaktır.$unknownNote';
  }
}

class _ProfileAllergenEntry {
  const _ProfileAllergenEntry({
    required this.rawLabel,
    required this.normalizedKey,
    required this.foldedPhrase,
  });

  final String rawLabel;
  final String normalizedKey;
  final String foldedPhrase;
}
