import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

/// Son kullanma tarihi takip takvimi ekranı (Faz 2'de tam içerikle doldurulacak).
class ExpiryScreen extends StatelessWidget {
  const ExpiryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.navExpiryLabel)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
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
                  const SizedBox(height: 16),
                  Text('Ürün Takvimi', style: textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Açtığın ürünlerin PAO sürelerini ve son kullanma '
                    'tarihlerini buradan kolayca takip edebilirsin.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
