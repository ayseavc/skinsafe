import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/ingredient.dart';
import '../../../domain/models/safety_level.dart';
import '../../../domain/models/user_skin_profile.dart';
import '../../../domain/services/skin_analysis_engine.dart';
import '../../profile/application/profile_controller.dart';

/// Tam Türkçe INCI içerik sözlüğü ekranı.
class DictionaryScreen extends ConsumerStatefulWidget {
  const DictionaryScreen({super.key});

  @override
  ConsumerState<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends ConsumerState<DictionaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  SafetyLevel? _filter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = null;
    });
  }

  void _showIngredientDetailSheet({
    required BuildContext context,
    required Ingredient ingredient,
    required List<String> matchedAllergens,
    required SkinAnalysisEngine engine,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _IngredientDetailSheet(
        ingredient: ingredient,
        matchedAllergens: matchedAllergens,
        engine: engine,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(ingredientRepositoryProvider);
    final engine = ref.read(skinAnalysisEngineProvider);
    final profile =
        ref.watch(userProfileProvider).value ?? UserSkinProfile.defaultProfile;

    final all = repo.getAll();
    final safeCount = repo.filterBySafety(SafetyLevel.safe).length;
    final cautionCount = repo.filterBySafety(SafetyLevel.caution).length;
    final riskyCount = repo.filterBySafety(SafetyLevel.risky).length;
    final items = repo.search(_query, safetyFilter: _filter);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('İçerik Sözlüğü')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _CountBadge(
                          label: 'Güvenli',
                          count: safeCount,
                          color: AppColors.safe,
                          surfaceColor: AppColors.safeSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CountBadge(
                          label: 'Dikkat',
                          count: cautionCount,
                          color: AppColors.caution,
                          surfaceColor: AppColors.cautionSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CountBadge(
                          label: 'Riskli',
                          count: riskyCount,
                          color: AppColors.risky,
                          surfaceColor: AppColors.riskySurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: '${all.length} içerikte ara (ör. Niasinamid)',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                              tooltip: 'Aramayı Temizle',
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Tümü'),
                          selected: _filter == null,
                          onSelected: (_) => setState(() => _filter = null),
                          selectedColor: AppColors.primarySage,
                          labelStyle: TextStyle(
                            color: _filter == null
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        for (final level in SafetyLevel.values) ...[
                          ChoiceChip(
                            label: Text(level.labelTr),
                            selected: _filter == level,
                            onSelected: (_) => setState(() => _filter = level),
                            selectedColor: AppColors.primarySage,
                            labelStyle: TextStyle(
                              color: _filter == level
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 44,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Aramanla eşleşen içerik bulunamadı.',
                              textAlign: TextAlign.center,
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _clearFilters,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Filtreyi Temizle'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, index) {
                        final ingredient = items[index];
                        final matchedAllergens = engine.matchedAllergenLabels(
                          ingredient,
                          profile,
                        );
                        return _IngredientTile(
                          ingredient: ingredient,
                          hasProfileAllergen: matchedAllergens.isNotEmpty,
                          onTap: () => _showIngredientDetailSheet(
                            context: ctx,
                            ingredient: ingredient,
                            matchedAllergens: matchedAllergens,
                            engine: engine,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({
    required this.label,
    required this.count,
    required this.color,
    required this.surfaceColor,
  });

  final String label;
  final int count;
  final Color color;
  final Color surfaceColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text('$count', style: textTheme.titleLarge?.copyWith(color: color)),
          Text(label, style: textTheme.bodySmall?.copyWith(color: color)),
        ],
      ),
    );
  }
}

class _IngredientTile extends StatelessWidget {
  const _IngredientTile({
    required this.ingredient,
    required this.hasProfileAllergen,
    required this.onTap,
  });

  final Ingredient ingredient;
  final bool hasProfileAllergen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (color, surface) = switch (ingredient.baseSafety) {
      SafetyLevel.safe => (AppColors.safe, AppColors.safeSurface),
      SafetyLevel.caution => (AppColors.caution, AppColors.cautionSurface),
      SafetyLevel.risky => (AppColors.risky, AppColors.riskySurface),
    };

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      ingredient.turkishName,
                      style: textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(width: 8),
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
                      ingredient.baseSafety.labelTr,
                      style: textTheme.labelMedium?.copyWith(color: color),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${ingredient.inciName} • ${ingredient.functionTr}',
                style: textTheme.bodySmall,
              ),
              if (hasProfileAllergen) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.riskySurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.risky.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 14,
                        color: AppColors.risky,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Profilinde Alerjen',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.risky,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                ingredient.descriptionTr,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IngredientDetailSheet extends StatelessWidget {
  const _IngredientDetailSheet({
    required this.ingredient,
    required this.matchedAllergens,
    required this.engine,
  });

  final Ingredient ingredient;
  final List<String> matchedAllergens;
  final SkinAnalysisEngine engine;

  String _comedogenicLabel(int rating) {
    return switch (rating) {
      0 => 'Gözenek tıkamaz',
      1 => 'Çok düşük risk',
      2 => 'Düşük risk',
      3 => 'Orta risk',
      4 => 'Yüksek risk',
      _ => 'Çok yüksek risk',
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (color, surface) = switch (ingredient.baseSafety) {
      SafetyLevel.safe => (AppColors.safe, AppColors.safeSurface),
      SafetyLevel.caution => (AppColors.caution, AppColors.cautionSurface),
      SafetyLevel.risky => (AppColors.risky, AppColors.riskySurface),
    };

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        maxChildSize: 0.9,
        minChildSize: 0.45,
        builder: (ctx, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSage,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ingredient.turkishName,
                        style: textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(ingredient.inciName, style: textTheme.bodyMedium),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    ingredient.baseSafety.labelTr,
                    style: textTheme.labelMedium?.copyWith(color: color),
                  ),
                ),
              ],
            ),
            if (matchedAllergens.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.riskySurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.risky.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.risky,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Profilinde Alerjen: ${matchedAllergens.join(', ')} '
                        'hassasiyetinle eşleşiyor.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.risky,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            _DetailSection(
              title: 'Görevi',
              child: Text(ingredient.functionTr, style: textTheme.bodyLarge),
            ),
            const SizedBox(height: 14),
            _DetailSection(
              title: 'Açıklama',
              child: Text(
                ingredient.descriptionTr,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _DetailSection(
              title: 'Komedojenik Derece',
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softSageSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderSage),
                    ),
                    child: Text(
                      '${ingredient.comedogenicRating} / 5',
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.primarySageDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _comedogenicLabel(ingredient.comedogenicRating),
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            if (ingredient.aliases.isNotEmpty) ...[
              const SizedBox(height: 14),
              _DetailSection(
                title: 'Alternatif İsimler',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final alias in ingredient.aliases)
                      _TagChip(
                        label: alias,
                        backgroundColor: AppColors.softSageSurface,
                        textColor: AppColors.textPrimary,
                      ),
                  ],
                ),
              ),
            ],
            if (ingredient.beneficialFor.isNotEmpty) ...[
              const SizedBox(height: 14),
              _DetailSection(
                title: 'Faydalı Olduğu Cilt Tipleri',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final skinType in ingredient.beneficialFor)
                      _TagChip(
                        label: skinType.labelTr,
                        backgroundColor: AppColors.safeSurface,
                        textColor: AppColors.safe,
                      ),
                  ],
                ),
              ),
            ],
            if (ingredient.avoidFor.isNotEmpty) ...[
              const SizedBox(height: 14),
              _DetailSection(
                title: 'Kaçınılması Gereken Cilt Tipleri',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final skinType in ingredient.avoidFor)
                      _TagChip(
                        label: skinType.labelTr,
                        backgroundColor: AppColors.cautionSurface,
                        textColor: AppColors.caution,
                      ),
                  ],
                ),
              ),
            ],
            if (ingredient.allergenGroups.isNotEmpty) ...[
              const SizedBox(height: 14),
              _DetailSection(
                title: 'Alerjen Grupları',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final group in ingredient.allergenGroups)
                      _TagChip(
                        label: engine.allergenDisplayLabel(group),
                        backgroundColor: AppColors.riskySurface,
                        textColor: AppColors.risky,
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

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: textColor),
      ),
    );
  }
}
