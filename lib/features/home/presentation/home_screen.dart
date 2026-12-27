import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

/// SkinSafe ana sayfa ekranı (Faz 2'de tam içerikle doldurulacak).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.navHomeLabel)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softSageSurface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        AppConstants.appSubtitle,
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.primarySageDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'SkinSafe ile Cildini Tanı',
                      style: textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Ürün içeriklerini analiz et, cilt tipine uyum skorunu '
                      'gör ve rutinini güvenle takip et.',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Expanded(
                  child: _StatusChipCard(
                    label: 'Güvenli',
                    color: AppColors.safe,
                    surfaceColor: AppColors.safeSurface,
                    icon: Icons.verified_user_outlined,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _StatusChipCard(
                    label: 'Dikkat',
                    color: AppColors.caution,
                    surfaceColor: AppColors.cautionSurface,
                    icon: Icons.info_outline_rounded,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _StatusChipCard(
                    label: 'Riskli',
                    color: AppColors.risky,
                    surfaceColor: AppColors.riskySurface,
                    icon: Icons.warning_amber_rounded,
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

class _StatusChipCard extends StatelessWidget {
  const _StatusChipCard({
    required this.label,
    required this.color,
    required this.surfaceColor,
    required this.icon,
  });

  final String label;
  final Color color;
  final Color surfaceColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
