import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_shell.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/scan_history_entry.dart';
import '../../../domain/models/user_skin_profile.dart';
import '../../../domain/services/barcode_payload_parser.dart';
import '../../analysis/presentation/product_analysis_screen.dart';
import '../../home/application/home_providers.dart';
import '../../profile/application/profile_controller.dart';
import 'manual_inci_screen.dart';
import 'widgets/camera_scanner_viewport.dart';

/// Hızlı örnek demo barkodu.
class _SampleBarcode {
  const _SampleBarcode(this.label, this.barcode);

  final String label;
  final String barcode;
}

/// Canlı kamera barkod tarama, manuel barkod girişi ve manuel INCI yönlendirme ekranı.
class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  static const List<_SampleBarcode> _samples = [
    _SampleBarcode('Hydra Boost', '8680125456769'),
    _SampleBarcode('CeraVe Cleanser', '3337875597197'),
    _SampleBarcode('Sebamed Sun', '4103040012340'),
  ];

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  static const Duration _duplicateCooldown = Duration(milliseconds: 2500);

  final TextEditingController _barcodeController = TextEditingController();
  bool _torchEnabled = false;
  bool _isProcessing = false;
  bool _isRouteOpen = false;
  String? _statusMessage;
  String? _errorMessage;
  String? _lastScannedBarcode;
  DateTime? _lastScanTime;

  @override
  void dispose() {
    _barcodeController.dispose();
    super.dispose();
  }

  Future<void> _pushLockedRoute(Route<void> route) async {
    if (_isRouteOpen) return;
    setState(() {
      _isRouteOpen = true;
      _isProcessing = false;
      _statusMessage = null;
    });
    try {
      await Navigator.of(context).push(route);
    } finally {
      if (mounted) {
        setState(() {
          _isRouteOpen = false;
          _lastScannedBarcode = null;
          _lastScanTime = null;
        });
      }
    }
  }

  Future<void> _handleBarcode(
    String rawBarcode, {
    bool bypassCooldown = false,
  }) async {
    if (_isProcessing || _isRouteOpen) return;

    final parsed = BarcodePayloadParser.parse(rawBarcode);
    if (parsed.kind == BarcodePayloadKind.invalid) {
      setState(() {
        _errorMessage = 'Lütfen geçerli bir barkod numarası gir.';
        _statusMessage = null;
      });
      return;
    }

    if (parsed.isUnsupportedQr) {
      setState(() {
        _errorMessage =
            'Bu bir ürün barkodu değil (web/metin QR). Lütfen ürünün çizgili '
            'barkodunu okutun veya manuel/OCR analiz yapın.';
        _statusMessage = null;
      });
      return;
    }

    final cleaned = parsed.primaryBarcode!;

    final now = DateTime.now();
    if (!bypassCooldown &&
        _lastScannedBarcode == cleaned &&
        _lastScanTime != null &&
        now.difference(_lastScanTime!) < _duplicateCooldown) {
      return;
    }

    _lastScannedBarcode = cleaned;
    _lastScanTime = now;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _statusMessage = 'Barkod algılandı! Ürün bilgileri getiriliyor...';
    });

    try {
      final lookupService = ref.read(hybridProductLookupServiceProvider);
      final lookup = await lookupService.lookupByBarcode(cleaned);

      if (!mounted) return;

      if (lookup.isPartial && lookup.product != null) {
        final partial = lookup.product!;
        await _pushLockedRoute(
          MaterialPageRoute<void>(
            builder: (_) => ManualInciScreen(
              initialBarcode: partial.barcode.isEmpty
                  ? cleaned
                  : partial.barcode,
              initialName: partial.name,
              initialBrand: partial.brand,
              notFoundMessage:
                  'Ürün bulundu (${partial.name}), ancak içerik listesi eksik. '
                  'Aşağıdan INCI listesini yapıştırabilir veya ürün arkasının '
                  'fotoğrafını çekebilirsin.',
            ),
          ),
        );
        return;
      }

      if (!lookup.isFound || lookup.product == null) {
        await _pushLockedRoute(
          MaterialPageRoute<void>(
            builder: (_) => ManualInciScreen(
              initialBarcode: cleaned,
              notFoundMessage:
                  '$cleaned barkodlu ürün katalogda veya Open Beauty Facts '
                  'veritabanında bulunamadı. İçerik listesini aşağıya '
                  'yapıştırarak analiz edebilirsin.',
            ),
          ),
        );
        return;
      }

      final product = lookup.product!;
      final profile = await ref
          .read(userProfileProvider.future)
          .catchError((_) => UserSkinProfile.defaultProfile);
      final dictionaryRepo = ref.read(ingredientRepositoryProvider);
      final result = ref
          .read(skinAnalysisEngineProvider)
          .analyze(
            product: product,
            profile: profile,
            dictionary: dictionaryRepo.getAll(),
            dictionaryIndex: dictionaryRepo.dictionaryIndex,
          );

      await ref
          .read(scanHistoryRepositoryProvider)
          .addEntry(
            ScanHistoryEntry(
              id: 'scan_${DateTime.now().microsecondsSinceEpoch}',
              barcode: product.barcode,
              productName: product.name,
              brand: product.brand,
              compatibilityScore: result.compatibilityScore,
              verdict: result.verdict,
              scannedAt: DateTime.now(),
              cacheKey: product.barcode,
            ),
          );
      ref.invalidate(scanHistoryProvider);

      if (!mounted) return;
      await _pushLockedRoute(
        MaterialPageRoute<void>(
          builder: (_) => ProductAnalysisScreen(result: result),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _statusMessage = null;
        _errorMessage =
            'Ürün bilgileri alınırken bir bağlantı hatası oluştu. '
            'Tekrar deneyebilir veya manuel içerik analizi yapabilirsin.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeTab = ref.watch(navigationTabProvider);
    final cameraBuilder = ref.watch(scannerCameraBuilderProvider);
    final textTheme = Theme.of(context).textTheme;
    final isBusy = _isProcessing || _isRouteOpen;
    final isScannerActive = activeTab == 1 && !isBusy;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.navScannerLabel),
        actions: [
          IconButton(
            onPressed: () {
              setState(() => _torchEnabled = !_torchEnabled);
            },
            tooltip: _torchEnabled ? 'Flaş Kapat' : 'Flaş Aç',
            icon: Icon(
              _torchEnabled ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: _torchEnabled
                  ? AppColors.primarySageDark
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Canlı kamera önizleme alanı
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 230,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    cameraBuilder(
                      context,
                      (barcode) => _handleBarcode(barcode),
                      _torchEnabled,
                      isScannerActive,
                    ),
                    IgnorePointer(
                      child: Center(
                        child: Container(
                          width: 210,
                          height: 120,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.primarySage,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Barkodu çerçevenin içine hizala veya aşağıdan elle sorgula.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),

            if (_statusMessage != null) ...[
              const SizedBox(height: 14),
              Card(
                color: AppColors.softSageSurface,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primarySage,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 14),
              Card(
                color: AppColors.riskySurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: AppColors.risky.withValues(alpha: 0.35),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.risky,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 18),

            // Manuel barkod girişi
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Barkodu Elle Gir', style: textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _barcodeController,
                            keyboardType: TextInputType.number,
                            onSubmitted: (value) =>
                                _handleBarcode(value, bypassCooldown: true),
                            decoration: const InputDecoration(
                              hintText: 'Örn: 8680125456769',
                              prefixIcon: Icon(Icons.qr_code_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: isBusy
                              ? null
                              : () => _handleBarcode(
                                  _barcodeController.text,
                                  bypassCooldown: true,
                                ),
                          child: const Text('Sorgula'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text('Hızlı Örnek Barkodlar', style: textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final sample in ScannerScreen._samples)
                          ActionChip(
                            label: Text(sample.label),
                            avatar: const Icon(
                              Icons.bolt_rounded,
                              size: 16,
                              color: AppColors.primarySageDark,
                            ),
                            onPressed: isBusy
                                ? null
                                : () {
                                    _barcodeController.text = sample.barcode;
                                    _handleBarcode(
                                      sample.barcode,
                                      bypassCooldown: true,
                                    );
                                  },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Doğrudan Manuel INCI Yapıştırma
            OutlinedButton.icon(
              onPressed: isBusy
                  ? null
                  : () {
                      _pushLockedRoute(
                        MaterialPageRoute<void>(
                          builder: (_) => ManualInciScreen(
                            initialBarcode: _barcodeController.text.trim(),
                          ),
                        ),
                      );
                    },
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Fotoğraftan OCR / Manuel INCI Analizi'),
            ),
          ],
        ),
      ),
    );
  }
}
