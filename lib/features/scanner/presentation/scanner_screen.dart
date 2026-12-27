import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

/// Barkod ve içerik tarama ekranı (Faz 2'de tam içerikle doldurulacak).
class ScannerScreen extends StatelessWidget {
  const ScannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.navScannerLabel)),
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
                      Icons.qr_code_scanner_rounded,
                      size: 32,
                      color: AppColors.primarySage,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Ürün ve İçerik Tara', style: textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Barkod okutarak veya INCI içerik listesini yapıştırarak '
                    'anında cilt uyumluluk analizi başlatabilirsin.',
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
