import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_shell.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/analysis_result.dart';
import '../../../domain/models/scan_history_entry.dart';
import '../../../domain/models/user_skin_profile.dart';
import '../../analysis/presentation/product_analysis_screen.dart';
import '../../dictionary/presentation/dictionary_screen.dart';
import '../../profile/application/profile_controller.dart';
import '../../recommendations/presentation/recommendations_screen.dart';
import '../application/home_providers.dart';

/// Kişiselleştirilmiş SkinSafe ana sayfa paneli.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile =
        ref.watch(userProfileProvider).value ?? UserSkinProfile.defaultProfile;
    final historyAsync = ref.watch(scanHistoryProvider);
    final textTheme = Theme.of(context).textTheme;

    final isDefaultName =
        profile.displayName.trim().isEmpty ||
        profile.displayName == UserSkinProfile.defaultProfile.displayName;
    final greeting = isDefaultName
        ? 'Merhaba!'
        : 'Merhaba, ${profile.displayName}';

    final allergenSummary = profile.allergens.isEmpty
        ? 'Alerjen yok'
        : '${profile.allergens.length} alerjen';

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.navHomeLabel)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Karşılama & aktif cilt profili özeti kartı
            Card(
              color: AppColors.softSageSurface,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceWhite,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.eco_rounded,
                            color: AppColors.primarySage,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(greeting, style: textTheme.headlineSmall),
                              const SizedBox(height: 2),
                              Text(
                                AppConstants.appSubtitle,
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _ProfileBadge(
                          icon: Icons.spa_outlined,
                          label: 'Cilt Tipi: ${profile.skinType.labelTr}',
                        ),
                        _ProfileBadge(
                          icon: Icons.tune_rounded,
                          label:
                              'Hassasiyet: ${profile.sensitivityLevel.labelTr}',
                        ),
                        _ProfileBadge(
                          icon: Icons.health_and_safety_outlined,
                          label: allergenSummary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // 6 Hızlı İşlem Kartı
            Text('Hızlı İşlemler', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            GridView(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 116,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _QuickActionCard(
                  title: 'Barkod Tara',
                  subtitle: 'Ürün analizi başlat',
                  icon: Icons.qr_code_scanner_rounded,
                  onTap: () =>
                      ref.read(navigationTabProvider.notifier).selectTab(1),
                ),
                _QuickActionCard(
                  title: 'Alerji Profilim',
                  subtitle: 'Alerjenlerini yönet',
                  icon: Icons.health_and_safety_outlined,
                  onTap: () {
                    ref
                        .read(profileFocusSectionProvider.notifier)
                        .focus(ProfileFocusSection.allergens);
                    ref.read(navigationTabProvider.notifier).selectTab(3);
                  },
                ),
                _QuickActionCard(
                  title: 'Cilt Tipim',
                  subtitle: profile.skinType.labelTr,
                  icon: Icons.spa_outlined,
                  onTap: () {
                    ref
                        .read(profileFocusSectionProvider.notifier)
                        .focus(ProfileFocusSection.skinType);
                    ref.read(navigationTabProvider.notifier).selectTab(3);
                  },
                ),
                _QuickActionCard(
                  title: 'Önerilen Ürünler',
                  subtitle: 'Cildine en uyumlular',
                  icon: Icons.auto_awesome_outlined,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RecommendationsScreen(),
                      ),
                    );
                  },
                ),
                _QuickActionCard(
                  title: 'İçerik Sözlüğü',
                  subtitle: 'INCI rehberinde ara',
                  icon: Icons.menu_book_outlined,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DictionaryScreen(),
                      ),
                    );
                  },
                ),
                _QuickActionCard(
                  title: 'Son Kullanım Takibi',
                  subtitle: 'PAO ve SKT takvimi',
                  icon: Icons.calendar_today_outlined,
                  onTap: () =>
                      ref.read(navigationTabProvider.notifier).selectTab(2),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Son Taramalar Bölümü
            Text('Son Taramalar', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            historyAsync.when(
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primarySage,
                    ),
                  ),
                ),
              ),
              error: (_, _) => const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Tarama geçmişi şu anda görüntülenemiyor.'),
                ),
              ),
              data: (entries) {
                if (entries.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: const BoxDecoration(
                              color: AppColors.softSageSurface,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.history_rounded,
                              color: AppColors.primarySage,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Henüz tarama yapmadın',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'İlk ürününün barkodunu tarayarak uyumluluk '
                            'raporunu burada görebilirsin.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => ref
                                .read(navigationTabProvider.notifier)
                                .selectTab(1),
                            icon: const Icon(Icons.qr_code_scanner_rounded),
                            label: const Text('Ürün Taramaya Başla'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final visible = entries.take(3).toList();
                return Column(
                  children: [
                    for (final entry in visible) ...[
                      _RecentScanCard(
                        entry: entry,
                        onTap: () async {
                          final lookupKey =
                              (entry.cacheKey != null &&
                                  entry.cacheKey!.trim().isNotEmpty)
                              ? entry.cacheKey!.trim()
                              : entry.barcode;
                          final cachedRepo = ref.read(
                            cachedProductRepositoryProvider,
                          );
                          var product = await cachedRepo.findByBarcode(
                            lookupKey,
                          );
                          product ??= entry.barcode.trim().isEmpty
                              ? null
                              : await cachedRepo.findByBarcode(entry.barcode);
                          product ??= ref
                              .read(productRepositoryProvider)
                              .findByBarcode(entry.barcode);
                          if (!context.mounted) return;
                          if (product == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Bu ürünün yerel içeriği bulunamadı; '
                                  'Tara sekmesinden tekrar sorgulayabilirsin.',
                                ),
                              ),
                            );
                            return;
                          }
                          final dictionaryRepo = ref.read(
                            ingredientRepositoryProvider,
                          );
                          final analysis = ref
                              .read(skinAnalysisEngineProvider)
                              .analyze(
                                product: product,
                                profile: profile,
                                dictionary: dictionaryRepo.getAll(),
                                dictionaryIndex: dictionaryRepo.dictionaryIndex,
                              );
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ProductAnalysisScreen(result: analysis),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileBadge extends StatelessWidget {
  const _ProfileBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSage),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primarySageDark),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.softSageSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primarySageDark, size: 20),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall,
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentScanCard extends StatelessWidget {
  const _RecentScanCard({required this.entry, required this.onTap});

  final ScanHistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (color, surface) = switch (entry.verdict) {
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

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  entry.verdict == CompatibilityVerdict.insufficientData
                      ? '—'
                      : '${entry.compatibilityScore}',
                  style: textTheme.titleMedium?.copyWith(color: color),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.productName, style: textTheme.titleSmall),
                    Text(entry.brand, style: textTheme.bodySmall),
                  ],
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
                  entry.verdict.labelTr,
                  style: textTheme.labelMedium?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
