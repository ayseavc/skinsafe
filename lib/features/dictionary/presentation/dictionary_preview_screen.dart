import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/ingredient.dart';
import '../../../domain/models/safety_level.dart';

/// Türkçe INCI içerik sözlüğünün özet ve arama önizleme ekranı.
class DictionaryPreviewScreen extends ConsumerStatefulWidget {
  const DictionaryPreviewScreen({super.key});

  @override
  ConsumerState<DictionaryPreviewScreen> createState() =>
      _DictionaryPreviewScreenState();
}

class _DictionaryPreviewScreenState
    extends ConsumerState<DictionaryPreviewScreen> {
  String _query = '';
  SafetyLevel? _filter;

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(ingredientRepositoryProvider);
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
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: '${all.length} içerikte ara (ör. Niasinamid)',
                      prefixIcon: const Icon(Icons.search_rounded),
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
                        ),
                        const SizedBox(width: 8),
                        for (final level in SafetyLevel.values) ...[
                          ChoiceChip(
                            label: Text(level.labelTr),
                            selected: _filter == level,
                            onSelected: (_) => setState(() => _filter = level),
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
                      child: Text(
                        'Aramanla eşleşen içerik bulunamadı.',
                        style: textTheme.bodyMedium,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, index) =>
                          _IngredientTile(ingredient: items[index]),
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
  const _IngredientTile({required this.ingredient});

  final Ingredient ingredient;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (color, surface) = switch (ingredient.baseSafety) {
      SafetyLevel.safe => (AppColors.safe, AppColors.safeSurface),
      SafetyLevel.caution => (AppColors.caution, AppColors.cautionSurface),
      SafetyLevel.risky => (AppColors.risky, AppColors.riskySurface),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
            const SizedBox(height: 6),
            Text(ingredient.descriptionTr, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
