import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/clock_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/analysis_result.dart';
import '../../../domain/models/product.dart';
import '../../../domain/models/tracked_product.dart';
import '../../expiry/application/tracked_products_controller.dart';
import '../../scanner/presentation/manual_inci_screen.dart';
import 'ingredient_analysis_screen.dart';

/// Bir ürünün kişiselleştirilmiş cilt uyumluluk analizini gösteren ekran.
class ProductAnalysisScreen extends ConsumerWidget {
  const ProductAnalysisScreen({super.key, required this.result});

  final AnalysisResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final (verdictColor, verdictSurface) = switch (result.verdict) {
      CompatibilityVerdict.uygun => (AppColors.safe, AppColors.safeSurface),
      CompatibilityVerdict.dikkatliKullan => (
        AppColors.caution,
        AppColors.cautionSurface,
      ),
      CompatibilityVerdict.uygunDegil => (
        AppColors.risky,
        AppColors.riskySurface,
      ),
      CompatibilityVerdict.insufficientData => (
        AppColors.textSecondary,
        AppColors.softSageSurface,
      ),
    };

    final sourceLabel = switch (result.product.source) {
      ProductSource.localSeed || ProductSource.supabase => 'Katalog',
      ProductSource.openBeautyFacts => 'Open Beauty Facts',
      ProductSource.openProductsFacts => 'Open Products Facts',
      ProductSource.openFoodFacts => 'Open Food Facts',
      ProductSource.manual => 'Manuel Analiz',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Ürün Analizi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Ürün Başlık Kartı
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softSageSurface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        sourceLabel,
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.primarySageDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(result.product.name, style: textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      '${result.product.brand} • ${result.product.category}',
                      style: textTheme.bodyMedium,
                    ),
                    if (result.product.barcode.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Barkod: ${result.product.barcode}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Cilt Uyumluluk Skoru veya Boş İçerik Kartı
            if (result.hasNoIngredients) ...[
              Card(
                color: AppColors.softSageSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.borderSage),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 44,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'İçerik Verisi Eksik',
                        style: textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        result.summaryRecommendationTr,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ManualInciScreen(
                                initialName: result.product.name,
                                initialBrand: result.product.brand,
                                initialBarcode: result.product.barcode,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_note_rounded),
                        label: const Text('İçerik Listesini Manuel Gir'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ] else ...[
              Card(
                color: verdictSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: verdictColor.withValues(alpha: 0.3)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 112,
                        height: 112,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CircularProgressIndicator(
                              value: result.compatibilityScore / 100.0,
                              strokeWidth: 10,
                              backgroundColor: AppColors.surfaceWhite,
                              color: verdictColor,
                              strokeCap: StrokeCap.round,
                            ),
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${result.compatibilityScore}',
                                    style: textTheme.displaySmall?.copyWith(
                                      color: verdictColor,
                                    ),
                                  ),
                                  Text('/ 100', style: textTheme.bodySmall),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Cilt Uyumluluk Skoru',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: verdictColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          result.isLowCoverage
                              ? 'Kısmi Analiz (%${result.coveragePercent} tanındı)'
                              : result.verdict.labelTr,
                          style: textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '%${result.coveragePercent} içerik tanındı '
                        '(${result.recognizedCount}/${result.totalIngredientCount})',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          _QuickCountPill(
                            label: 'Güvenli',
                            count: result.safeIngredients.length,
                            color: AppColors.safe,
                          ),
                          _QuickCountPill(
                            label: 'Dikkat',
                            count: result.cautionIngredients.length,
                            color: AppColors.caution,
                          ),
                          _QuickCountPill(
                            label: 'Riskli',
                            count:
                                result.riskyIngredients.length +
                                result.allergenMatchedUnknowns.length,
                            color: AppColors.risky,
                          ),
                          if (result.unknownIngredients.isNotEmpty)
                            _QuickCountPill(
                              label: 'Bilinmeyen',
                              count: result.unknownIngredients.length,
                              color: AppColors.textSecondary,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              if (result.isLowCoverage) ...[
                Card(
                  color: AppColors.cautionSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: AppColors.caution.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.caution,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Düşük İçerik Kapsamı: İçeriklerin %50\'sinden azı '
                            'sözlükte bulunduğu için bu skor üst sınıra çekildi '
                            've kısmi analiz olarak işaretlendi.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ],

            // Alerji Uyarıları
            if (result.allergyWarnings.isNotEmpty) ...[
              Card(
                color: AppColors.riskySurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: AppColors.risky.withValues(alpha: 0.4),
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
                              'Alerji Profiline Göre Uyarılar',
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.risky,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final warning in result.allergyWarnings)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• $warning',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (!result.hasNoIngredients) ...[
              // Neden Bu Skor?
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Neden bu skor?', style: textTheme.titleMedium),
                      const SizedBox(height: 10),
                      if (result.scoreBreakdown.isEmpty)
                        Text(
                          'Riskli veya uyumsuz bileşen tespit edilmedi.',
                          style: textTheme.bodyMedium,
                        )
                      else
                        for (final item in result.scoreBreakdown) ...[
                          _ScoreBreakdownRow(item: item),
                          const SizedBox(height: 8),
                        ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Uyum Göstergeleri
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Uyum Göstergeleri', style: textTheme.titleMedium),
                      const SizedBox(height: 14),
                      _FitBar(
                        label: 'Cilt Tipine Uygunluk',
                        score: result.skinTypeFitScore,
                      ),
                      const SizedBox(height: 12),
                      _FitBar(
                        label: 'Hassas Cilt Uygunluğu',
                        score: result.sensitiveSkinFitScore,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Genel Değerlendirme / Öneri
            Card(
              color: AppColors.softSageSurface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Genel Değerlendirme / Öneri',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result.summaryRecommendationTr,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Aksiyon butonları
            if (!result.hasNoIngredients) ...[
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => IngredientAnalysisScreen(result: result),
                    ),
                  );
                },
                icon: const Icon(Icons.science_outlined),
                label: const Text('İçeriği İncele'),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: () => _showAddToTrackedSheet(context, ref),
              icon: const Icon(Icons.calendar_today_outlined),
              label: const Text('Ürünlerime Ekle'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddToTrackedSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    var selectedPao = 12;
    final notesController = TextEditingController();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final openedAt = ref.read(clockProvider)();
            final estimatedExpiry = TrackedProduct.calculateExpiryFromPao(
              openedAt,
              selectedPao,
            );

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'SKT Takibine Ekle',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    result.product.name,
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Açıldıktan Sonra Kullanım Süresi (PAO)',
                    style: Theme.of(ctx).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final months in [6, 12, 24])
                        ChoiceChip(
                          label: Text('$months Ay'),
                          selected: selectedPao == months,
                          onSelected: (_) {
                            setSheetState(() => selectedPao = months);
                          },
                          selectedColor: AppColors.primarySage,
                          labelStyle: TextStyle(
                            color: selectedPao == months
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Tahmini SKT: '
                    '${estimatedExpiry.day.toString().padLeft(2, '0')}.'
                    '${estimatedExpiry.month.toString().padLeft(2, '0')}.'
                    '${estimatedExpiry.year}',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Not (isteğe bağlı)',
                      hintText: 'Örn: Sabah rutinimde kullanıyorum',
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () async {
                      final now = ref.read(clockProvider)();
                      final tracked = TrackedProduct(
                        id: 'trk_${now.microsecondsSinceEpoch}',
                        barcode: result.product.barcode,
                        productName: result.product.name,
                        brand: result.product.brand,
                        category: result.product.category,
                        openedAt: openedAt,
                        paoMonths: selectedPao,
                        expiryDate: estimatedExpiry,
                        notes: notesController.text.trim().isEmpty
                            ? null
                            : notesController.text.trim(),
                      );
                      await ref
                          .read(trackedProductsProvider.notifier)
                          .upsert(tracked);
                      if (ctx.mounted) Navigator.of(ctx).pop(true);
                    },
                    child: const Text('Takvime Kaydet'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    notesController.dispose();

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ürün takvimine eklendi.'),
          backgroundColor: AppColors.primarySageDark,
        ),
      );
    }
  }
}

class _QuickCountPill extends StatelessWidget {
  const _QuickCountPill({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '$label: $count',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}

class _ScoreBreakdownRow extends StatelessWidget {
  const _ScoreBreakdownRow({required this.item});

  final ScoreBreakdownItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isPositive = item.delta > 0;
    final color = isPositive
        ? AppColors.safe
        : item.isAllergen || item.delta <= -15
        ? AppColors.risky
        : AppColors.caution;
    final surface = isPositive
        ? AppColors.safeSurface
        : item.isAllergen || item.delta <= -15
        ? AppColors.riskySurface
        : AppColors.cautionSurface;
    final deltaText = isPositive ? '+${item.delta}' : '${item.delta}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            deltaText,
            style: textTheme.labelMedium?.copyWith(color: color),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.ingredientName, style: textTheme.titleSmall),
              Text(item.reasonTr, style: textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _FitBar extends StatelessWidget {
  const _FitBar({required this.label, required this.score});

  final String label;
  final int score;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final barColor = score >= 75
        ? AppColors.safe
        : score >= 50
        ? AppColors.caution
        : AppColors.risky;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: textTheme.titleSmall),
            Text(
              '%$score',
              style: textTheme.titleSmall?.copyWith(color: barColor),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: score / 100.0,
            minHeight: 8,
            backgroundColor: AppColors.softSageSurface,
            color: barColor,
          ),
        ),
      ],
    );
  }
}
