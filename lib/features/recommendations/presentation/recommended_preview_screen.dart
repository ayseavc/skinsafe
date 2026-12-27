import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/analysis_result.dart';
import '../../../domain/models/user_skin_profile.dart';
import '../../profile/application/profile_controller.dart';

/// Kullanıcının cilt profiline göre önerilen ürünleri gösteren hafif önizleme ekranı.
class RecommendedPreviewScreen extends ConsumerWidget {
  const RecommendedPreviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile =
        ref.watch(userProfileProvider).value ?? UserSkinProfile.defaultProfile;
    final recommendations = ref
        .read(productRepositoryProvider)
        .getRecommendations(
          profile: profile,
          dictionary: ref.read(ingredientRepositoryProvider).getAll(),
          engine: ref.read(skinAnalysisEngineProvider),
          limit: 12,
        );
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Önerilen Ürünler')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              color: AppColors.softSageSurface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${profile.skinType.labelTr} cildin ve '
                  '${profile.sensitivityLevel.labelTr.toLowerCase()} '
                  'hassasiyet profiline göre en uyumlu ürünler listeleniyor.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (final item in recommendations) ...[
              _RecommendationTile(result: item),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  const _RecommendationTile({required this.result});

  final AnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (badgeColor, badgeSurface) = switch (result.verdict) {
      CompatibilityVerdict.uygun => (AppColors.safe, AppColors.safeSurface),
      CompatibilityVerdict.dikkatliKullan => (
        AppColors.caution,
        AppColors.cautionSurface,
      ),
      CompatibilityVerdict.uygunDegil => (
        AppColors.risky,
        AppColors.riskySurface,
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: badgeSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
              ),
              alignment: Alignment.center,
              child: Text(
                '${result.compatibilityScore}',
                style: textTheme.titleMedium?.copyWith(color: badgeColor),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(result.product.name, style: textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    '${result.product.brand} • ${result.product.category}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: badgeSurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                result.verdict.labelTr,
                style: textTheme.labelMedium?.copyWith(color: badgeColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
