import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_shell.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/tracked_product.dart';
import '../application/tracked_products_controller.dart';
import 'tracked_product_detail_screen.dart';
import 'widgets/tracked_product_form_sheet.dart';

/// Son kullanma tarihi takip takvimi ve ürün listesi ekranı.
class ExpiryScreen extends ConsumerStatefulWidget {
  const ExpiryScreen({super.key});

  @override
  ConsumerState<ExpiryScreen> createState() => _ExpiryScreenState();
}

class _ExpiryScreenState extends ConsumerState<ExpiryScreen> {
  ExpiryFilter _selectedFilter = ExpiryFilter.all;

  Future<void> _confirmAndDelete(TrackedProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ürünü Sil'),
        content: Text(
          '"${product.productName}" ürününü takviminden silmek istediğine '
          'emin misin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.risky,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await ref.read(trackedProductsProvider.notifier).delete(product.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ürün takviminden silindi.'),
          backgroundColor: AppColors.primarySageDark,
        ),
      );
    }
  }

  String _remainingBadgeLabel(TrackedProduct product, DateTime now) {
    final diff = product.remainingDuration(now: now);
    if (diff.isNegative) return 'Süresi doldu';
    final days = diff.inDays;
    if (days == 0) return 'Son gün';
    return '$days Gün kaldı';
  }

  @override
  Widget build(BuildContext context) {
    final trackedAsync = ref.watch(trackedProductsProvider);
    final warningThreshold =
        ref.watch(expiryWarningThresholdProvider).value ??
        AppConstants.expiryWarningDays;
    final now = ref.read(clockProvider)();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ürün Takvimi'),
        actions: [
          IconButton(
            onPressed: () => showTrackedProductFormSheet(context),
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Ürün Ekle',
          ),
        ],
      ),
      body: SafeArea(
        child: trackedAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primarySage),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Ürün listesi şu anda yüklenemedi.',
                style: textTheme.bodyMedium,
              ),
            ),
          ),
          data: (products) {
            if (products.isEmpty) {
              return _EmptyState(
                onAddProduct: () => showTrackedProductFormSheet(context),
                onScanBarcode: () =>
                    ref.read(navigationTabProvider.notifier).selectTab(1),
                onLoadSamples: () => ref
                    .read(trackedProductsProvider.notifier)
                    .loadSampleProducts(),
              );
            }

            final safeCount = products
                .where(
                  (p) =>
                      p.status(
                        now: now,
                        warningThresholdDays: warningThreshold,
                      ) ==
                      ExpiryStatus.safe,
                )
                .length;
            final expiringCount = products
                .where(
                  (p) =>
                      p.status(
                        now: now,
                        warningThresholdDays: warningThreshold,
                      ) ==
                      ExpiryStatus.expiringSoon,
                )
                .length;
            final expiredCount = products
                .where(
                  (p) =>
                      p.status(
                        now: now,
                        warningThresholdDays: warningThreshold,
                      ) ==
                      ExpiryStatus.expired,
                )
                .length;

            final filtered = products.where((p) {
              final status = p.status(
                now: now,
                warningThresholdDays: warningThreshold,
              );
              return switch (_selectedFilter) {
                ExpiryFilter.all => true,
                ExpiryFilter.safe => status == ExpiryStatus.safe,
                ExpiryFilter.expiringSoon =>
                  status == ExpiryStatus.expiringSoon,
                ExpiryFilter.expired => status == ExpiryStatus.expired,
              };
            }).toList();

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Uygulama içi yaklaşan SKT uyarı bandı
                if (expiredCount > 0 || expiringCount > 0) ...[
                  _AlertBanner(
                    expiredCount: expiredCount,
                    expiringCount: expiringCount,
                    thresholdDays: warningThreshold,
                  ),
                  const SizedBox(height: 14),
                ],

                // Durum özet kartı
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SummaryStat(
                            label: 'Güvenli',
                            count: safeCount,
                            color: AppColors.safe,
                            surfaceColor: AppColors.safeSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryStat(
                            label: 'Yaklaşıyor',
                            count: expiringCount,
                            color: AppColors.caution,
                            surfaceColor: AppColors.cautionSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryStat(
                            label: 'Süresi Doldu',
                            count: expiredCount,
                            color: AppColors.risky,
                            surfaceColor: AppColors.riskySurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Hatırlatma eşiği seçici
                Card(
                  color: AppColors.softSageSurface,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.notifications_active_outlined,
                              size: 18,
                              color: AppColors.primarySageDark,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Hatırlatma Eşiği',
                              style: textTheme.titleSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final days
                                in ExpiryWarningThresholdController
                                    .supportedThresholds)
                              ChoiceChip(
                                label: Text('$days Gün'),
                                selected: warningThreshold == days,
                                onSelected: (_) => ref
                                    .read(
                                      expiryWarningThresholdProvider.notifier,
                                    )
                                    .setThreshold(days),
                                selectedColor: AppColors.primarySage,
                                labelStyle: TextStyle(
                                  color: warningThreshold == days
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Durum Filtreleri
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChipItem(
                        label: 'Tümü',
                        selected: _selectedFilter == ExpiryFilter.all,
                        onSelected: () =>
                            setState(() => _selectedFilter = ExpiryFilter.all),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipItem(
                        label: 'Güvenli (>$warningThreshold gün)',
                        selected: _selectedFilter == ExpiryFilter.safe,
                        onSelected: () =>
                            setState(() => _selectedFilter = ExpiryFilter.safe),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipItem(
                        label: 'Yaklaşıyor (<=$warningThreshold gün)',
                        selected: _selectedFilter == ExpiryFilter.expiringSoon,
                        onSelected: () => setState(
                          () => _selectedFilter = ExpiryFilter.expiringSoon,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipItem(
                        label: 'Süresi Doldu',
                        selected: _selectedFilter == ExpiryFilter.expired,
                        onSelected: () => setState(
                          () => _selectedFilter = ExpiryFilter.expired,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (filtered.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          'Seçili filtrede takip edilen ürün bulunmuyor.',
                          style: textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  )
                else
                  for (final product in filtered) ...[
                    _TrackedProductCard(
                      product: product,
                      status: product.status(
                        now: now,
                        warningThresholdDays: warningThreshold,
                      ),
                      badgeText: _remainingBadgeLabel(product, now),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => TrackedProductDetailScreen(
                              productId: product.id,
                              initialProduct: product,
                            ),
                          ),
                        );
                      },
                      onEdit: () => showTrackedProductFormSheet(
                        context,
                        existing: product,
                      ),
                      onDelete: () => _confirmAndDelete(product),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.onAddProduct,
    required this.onScanBarcode,
    required this.onLoadSamples,
  });

  final VoidCallback onAddProduct;
  final VoidCallback onScanBarcode;
  final VoidCallback onLoadSamples;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: AppColors.softSageSurface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.calendar_today_rounded,
                      size: 30,
                      color: AppColors.primarySage,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Henüz takip ettiğin ürün yok',
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Açtığın ürünlerin PAO sürelerini ve son kullanma tarihlerini '
                  'buradan ekleyerek kolayca takip edebilirsin.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: onAddProduct,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Ürün Ekle'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onScanBarcode,
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Barkod Tara'),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: onLoadSamples,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Örnek Ürünleri Yükle'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.expiredCount,
    required this.expiringCount,
    required this.thresholdDays,
  });

  final int expiredCount;
  final int expiringCount;
  final int thresholdDays;

  @override
  Widget build(BuildContext context) {
    final hasExpired = expiredCount > 0;
    final color = hasExpired ? AppColors.risky : AppColors.caution;
    final surface = hasExpired
        ? AppColors.riskySurface
        : AppColors.cautionSurface;

    final parts = <String>[];
    if (expiredCount > 0) {
      parts.add('$expiredCount ürünün süresi doldu');
    }
    if (expiringCount > 0) {
      parts.add(
        '$expiringCount ürün önümüzdeki $thresholdDays gün içinde dolacak',
      );
    }

    return Card(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              hasExpired
                  ? Icons.error_outline_rounded
                  : Icons.warning_amber_rounded,
              color: color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'SKT Uyarısı: ${parts.join(', ')}.',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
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
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text('$count', style: textTheme.titleLarge?.copyWith(color: color)),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.primarySage,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _TrackedProductCard extends StatelessWidget {
  const _TrackedProductCard({
    required this.product,
    required this.status,
    required this.badgeText,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final TrackedProduct product;
  final ExpiryStatus status;
  final String badgeText;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (color, surface) = switch (status) {
      ExpiryStatus.safe => (AppColors.safe, AppColors.safeSurface),
      ExpiryStatus.expiringSoon => (
        AppColors.caution,
        AppColors.cautionSurface,
      ),
      ExpiryStatus.expired => (AppColors.risky, AppColors.riskySurface),
    };

    final metaParts = [
      if (product.brand.trim().isNotEmpty) product.brand.trim(),
      if (product.category.trim().isNotEmpty) product.category.trim(),
    ];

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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.productName, style: textTheme.titleSmall),
                        if (metaParts.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            metaParts.join(' • '),
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ],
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
                      border: Border.all(color: color.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      badgeText,
                      style: textTheme.labelMedium?.copyWith(color: color),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.event_outlined,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'SKT: ${formatTurkishDate(product.expiryDate)}'
                      '${product.paoMonths != null ? ' • PAO ${product.paoMonths}A' : ''}',
                      style: textTheme.bodySmall,
                    ),
                  ),
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    tooltip: 'Düzenle',
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: AppColors.risky,
                    ),
                    tooltip: 'Sil',
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              if (status != ExpiryStatus.safe) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      status == ExpiryStatus.expired
                          ? Icons.error_outline_rounded
                          : Icons.warning_amber_rounded,
                      size: 15,
                      color: color,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        status == ExpiryStatus.expired
                            ? 'Bu ürünün son kullanım tarihi geçmiş; yenilemeni öneririz.'
                            : 'Son kullanım tarihi yaklaşıyor; kullanmadan önce kontrol et.',
                        style: textTheme.bodySmall?.copyWith(color: color),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
