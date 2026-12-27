import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/clock_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../domain/models/tracked_product.dart';
import '../application/tracked_products_controller.dart';
import 'widgets/tracked_product_form_sheet.dart';

/// Bir takip ürününün saniye bazlı canlı SKT geri sayımını ve detaylarını gösteren ekran.
class TrackedProductDetailScreen extends ConsumerStatefulWidget {
  const TrackedProductDetailScreen({
    super.key,
    required this.productId,
    this.initialProduct,
  });

  final String productId;
  final TrackedProduct? initialProduct;

  @override
  ConsumerState<TrackedProductDetailScreen> createState() =>
      _TrackedProductDetailScreenState();
}

class _TrackedProductDetailScreenState
    extends ConsumerState<TrackedProductDetailScreen> {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = ref.read(clockProvider)();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _now = ref.read(clockProvider)();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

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
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ürün takviminden silindi.'),
          backgroundColor: AppColors.primarySageDark,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(trackedProductsProvider).value;
    final warningThreshold =
        ref.watch(expiryWarningThresholdProvider).value ??
        AppConstants.expiryWarningDays;

    TrackedProduct? product;
    if (items != null) {
      for (final item in items) {
        if (item.id == widget.productId) {
          product = item;
          break;
        }
      }
    }
    product ??= widget.initialProduct;

    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('SKT Detayı')),
        body: const Center(child: Text('Takip edilen ürün bulunamadı.')),
      );
    }

    final current = product;
    final textTheme = Theme.of(context).textTheme;
    final status = current.status(
      now: _now,
      warningThresholdDays: warningThreshold,
    );
    final rawDiff = current.expiryDate.difference(_now);
    final clamped = rawDiff.isNegative ? Duration.zero : rawDiff;

    final days = clamped.inDays;
    final hours = clamped.inHours.remainder(24);
    final minutes = clamped.inMinutes.remainder(60);
    final seconds = clamped.inSeconds.remainder(60);

    final (
      statusColor,
      statusSurface,
      statusIcon,
      safetyMessage,
    ) = switch (status) {
      ExpiryStatus.safe => (
        AppColors.safe,
        AppColors.safeSurface,
        Icons.verified_outlined,
        'Ürünün son kullanım tarihi için yeterli süre bulunuyor. '
            'Kuru ve serin ortamda, ağzı kapalı şekilde saklamaya devam et.',
      ),
      ExpiryStatus.expiringSoon => (
        AppColors.caution,
        AppColors.cautionSurface,
        Icons.warning_amber_rounded,
        'Son kullanım tarihi yaklaşıyor ($warningThreshold gün eşiği '
            'içinde). Kullanmadan önce ürünün kokusu, rengi ve kıvamında '
            'değişiklik olup olmadığını kontrol et.',
      ),
      ExpiryStatus.expired => (
        AppColors.risky,
        AppColors.riskySurface,
        Icons.error_outline_rounded,
        'Bu ürünün son kullanım tarihi dolmuştur. Tahriş veya alerjik '
            'reaksiyon riskini önlemek için cildinde kullanmayı bırakman '
            've yeni bir ürünle değiştirmen önerilir.',
      ),
    };

    final subtitleParts = [
      if (current.brand.trim().isNotEmpty) current.brand.trim(),
      if (current.category.trim().isNotEmpty) current.category.trim(),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('SKT Detayı')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Başlık & Durum Kartı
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
                        color: statusSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 15, color: statusColor),
                          const SizedBox(width: 6),
                          Text(
                            status.labelTr,
                            style: textTheme.labelMedium?.copyWith(
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(current.productName, style: textTheme.headlineSmall),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitleParts.join(' • '),
                        style: textTheme.bodyMedium,
                      ),
                    ],
                    if (current.barcode.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Barkod: ${current.barcode}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Canlı Geri Sayım Kartı
            Card(
              color: statusSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: statusColor.withValues(alpha: 0.3)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Text(
                      status == ExpiryStatus.expired
                          ? 'Süre Doldu'
                          : 'Kalan Süre',
                      style: textTheme.titleMedium?.copyWith(
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _CountdownBox(
                            key: const Key('countdown_days'),
                            value: days.toString().padLeft(2, '0'),
                            label: 'Gün',
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CountdownBox(
                            key: const Key('countdown_hours'),
                            value: hours.toString().padLeft(2, '0'),
                            label: 'Saat',
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CountdownBox(
                            key: const Key('countdown_minutes'),
                            value: minutes.toString().padLeft(2, '0'),
                            label: 'Dakika',
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CountdownBox(
                            key: const Key('countdown_seconds'),
                            value: seconds.toString().padLeft(2, '0'),
                            label: 'Saniye',
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Güvenlik Mesajı
            Card(
              color: AppColors.softSageSurface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Güvenlik Durumu', style: textTheme.titleSmall),
                          const SizedBox(height: 4),
                          Text(
                            safetyMessage,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tarih ve PAO Bilgileri
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tarih Bilgileri', style: textTheme.titleMedium),
                    const SizedBox(height: 12),
                    _InfoRow(
                      label: 'Açılış Tarihi',
                      value: formatTurkishDate(current.openedAt),
                    ),
                    const Divider(height: 20),
                    _InfoRow(
                      label: 'PAO Süresi',
                      value: current.paoMonths != null
                          ? '${current.paoMonths} Ay'
                          : 'Manuel SKT girildi',
                    ),
                    const Divider(height: 20),
                    _InfoRow(
                      label: 'Son Kullanım Tarihi',
                      value: formatTurkishDate(current.expiryDate),
                    ),
                  ],
                ),
              ),
            ),
            if (current.notes != null && current.notes!.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Notlar', style: textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(
                        current.notes!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),

            // Düzenle & Sil Aksiyonları
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        showTrackedProductFormSheet(context, existing: current),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Düzenle'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.risky,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _confirmAndDelete(current),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Sil'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownBox extends StatelessWidget {
  const _CountdownBox({
    super.key,
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: textTheme.bodyMedium)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
