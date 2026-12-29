import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/models/analysis_result.dart';
import '../../../domain/models/ingredient.dart';
import '../../../domain/models/safety_level.dart';

enum _IngredientFilter { all, safe, caution, risky, unknown }

/// Bir ürünün tüm içeriklerini güvenlik sınıfı ve açıklamalarıyla gösteren ekran.
class IngredientAnalysisScreen extends StatefulWidget {
  const IngredientAnalysisScreen({super.key, required this.result});

  final AnalysisResult result;

  @override
  State<IngredientAnalysisScreen> createState() =>
      _IngredientAnalysisScreenState();
}

class _IngredientAnalysisScreenState extends State<IngredientAnalysisScreen> {
  _IngredientFilter _selectedFilter = _IngredientFilter.all;

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final textTheme = Theme.of(context).textTheme;
    final totalCount =
        result.safeIngredients.length +
        result.cautionIngredients.length +
        result.riskyIngredients.length +
        result.unknownIngredients.length;

    final allergenUnknownSet = result.allergenMatchedUnknowns.toSet();
    final riskyTotalCount =
        result.riskyIngredients.length + result.allergenMatchedUnknowns.length;

    final visibleMatched = <_DisplayIngredient>[
      if (_selectedFilter == _IngredientFilter.all ||
          _selectedFilter == _IngredientFilter.risky)
        for (final item in result.riskyIngredients)
          _DisplayIngredient(ingredient: item, safety: SafetyLevel.risky),
      if (_selectedFilter == _IngredientFilter.all ||
          _selectedFilter == _IngredientFilter.caution)
        for (final item in result.cautionIngredients)
          _DisplayIngredient(ingredient: item, safety: SafetyLevel.caution),
      if (_selectedFilter == _IngredientFilter.all ||
          _selectedFilter == _IngredientFilter.safe)
        for (final item in result.safeIngredients)
          _DisplayIngredient(ingredient: item, safety: SafetyLevel.safe),
    ];

    final visibleRiskyUnknowns = _selectedFilter == _IngredientFilter.risky
        ? result.allergenMatchedUnknowns
        : const <String>[];

    final showUnknown =
        result.unknownIngredients.isNotEmpty &&
        (_selectedFilter == _IngredientFilter.all ||
            _selectedFilter == _IngredientFilter.unknown);

    return Scaffold(
      appBar: AppBar(title: const Text('İçerik Analizi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(result.product.name, style: textTheme.titleLarge),
            const SizedBox(height: 2),
            Text(result.product.brand, style: textTheme.bodyMedium),
            const SizedBox(height: 16),

            // Filtre chip'leri
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'Tümü ($totalCount)',
                    selected: _selectedFilter == _IngredientFilter.all,
                    onTap: () =>
                        setState(() => _selectedFilter = _IngredientFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Güvenli (${result.safeIngredients.length})',
                    selected: _selectedFilter == _IngredientFilter.safe,
                    selectedColor: AppColors.safe,
                    onTap: () => setState(
                      () => _selectedFilter = _IngredientFilter.safe,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Dikkat (${result.cautionIngredients.length})',
                    selected: _selectedFilter == _IngredientFilter.caution,
                    selectedColor: AppColors.caution,
                    onTap: () => setState(
                      () => _selectedFilter = _IngredientFilter.caution,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Riskli ($riskyTotalCount)',
                    selected: _selectedFilter == _IngredientFilter.risky,
                    selectedColor: AppColors.risky,
                    onTap: () => setState(
                      () => _selectedFilter = _IngredientFilter.risky,
                    ),
                  ),
                  if (result.unknownIngredients.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Bilinmeyen (${result.unknownIngredients.length})',
                      selected: _selectedFilter == _IngredientFilter.unknown,
                      selectedColor: AppColors.textSecondary,
                      onTap: () => setState(
                        () => _selectedFilter = _IngredientFilter.unknown,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (visibleMatched.isEmpty &&
                visibleRiskyUnknowns.isEmpty &&
                !showUnknown)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'Bu filtrede gösterilecek içerik bulunmuyor.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                ),
              ),

            for (final entry in visibleMatched) ...[
              _IngredientDetailCard(
                ingredient: entry.ingredient,
                effectiveSafety: entry.safety,
              ),
              const SizedBox(height: 10),
            ],

            for (final name in visibleRiskyUnknowns) ...[
              _UnknownIngredientCard(name: name, isAllergen: true),
              const SizedBox(height: 8),
            ],

            if (showUnknown) ...[
              const SizedBox(height: 6),
              Text(
                'Bilinmeyen İçerikler (${result.unknownIngredients.length})',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Aşağıdaki maddeler henüz sözlüğümüzde yer almıyor; '
                'skor hesaplamasında kesin güvenli olarak sayılmamıştır.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              for (final name in result.unknownIngredients) ...[
                _UnknownIngredientCard(
                  name: name,
                  isAllergen: allergenUnknownSet.contains(name),
                ),
                const SizedBox(height: 8),
              ],
            ],

            if (result.allergyWarnings.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                color: AppColors.riskySurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: AppColors.risky.withValues(alpha: 0.35),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.risky,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Profil Bazlı Alerji Uyarıları',
                              style: textTheme.titleSmall?.copyWith(
                                color: AppColors.risky,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final warning in result.allergyWarnings) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• $warning',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UnknownIngredientCard extends StatelessWidget {
  const _UnknownIngredientCard({required this.name, required this.isAllergen});

  final String name;
  final bool isAllergen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      color: isAllergen ? AppColors.riskySurface : AppColors.surfaceWhite,
      shape: isAllergen
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.risky.withValues(alpha: 0.35)),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isAllergen
                    ? AppColors.surfaceWhite
                    : AppColors.softSageSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isAllergen
                    ? Icons.warning_amber_rounded
                    : Icons.help_outline_rounded,
                color: isAllergen ? AppColors.risky : AppColors.textSecondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: textTheme.titleSmall),
                  Text(
                    isAllergen
                        ? 'Profilindeki alerjenle eşleşti (sözlük dışı)'
                        : 'Sözlükte bulunamadı',
                    style: textTheme.bodySmall?.copyWith(
                      color: isAllergen
                          ? AppColors.risky
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isAllergen)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.risky,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Riskli (Alerjen)',
                  style: textTheme.labelSmall?.copyWith(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DisplayIngredient {
  const _DisplayIngredient({required this.ingredient, required this.safety});

  final Ingredient ingredient;
  final SafetyLevel safety;
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.selectedColor = AppColors.primarySage,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: selectedColor,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _IngredientDetailCard extends StatelessWidget {
  const _IngredientDetailCard({
    required this.ingredient,
    required this.effectiveSafety,
  });

  final Ingredient ingredient;
  final SafetyLevel effectiveSafety;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (color, surface) = switch (effectiveSafety) {
      SafetyLevel.safe => (AppColors.safe, AppColors.safeSurface),
      SafetyLevel.caution => (AppColors.caution, AppColors.cautionSurface),
      SafetyLevel.risky => (AppColors.risky, AppColors.riskySurface),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  ingredient.turkishName,
                  style: textTheme.titleSmall,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  effectiveSafety.labelTr,
                  style: textTheme.labelMedium?.copyWith(color: color),
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '${ingredient.inciName} • ${ingredient.functionTr}',
              style: textTheme.bodySmall,
            ),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                ingredient.descriptionTr,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (ingredient.comedogenicRating >= 3) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Komedojenik puan: ${ingredient.comedogenicRating}/5 '
                  '(gözenek tıkama eğilimi)',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.caution,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (ingredient.allergenGroups.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final group in ingredient.allergenGroups)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.riskySurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          group.replaceAll('_', ' '),
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.risky,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
