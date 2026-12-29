import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_colors.dart';

/// Kamera viewport bileşeni için enjekte edilebilir yapı imzası.
typedef ScannerCameraBuilder = Widget Function(
  BuildContext context,
  ValueChanged<String> onBarcodeDetected,
  bool torchEnabled,
  bool active,
);

/// Headless CI testlerinde sahte kamera enjekte edebilmek için provider.
final scannerCameraBuilderProvider = Provider<ScannerCameraBuilder>((ref) {
  return (context, onBarcodeDetected, torchEnabled, active) {
    return MobileScannerCameraViewport(
      onBarcodeDetected: onBarcodeDetected,
      torchEnabled: torchEnabled,
      active: active,
    );
  };
});

/// `mobile_scanner` tabanlı canlı kamera barkod tarayıcı görünümü.
class MobileScannerCameraViewport extends StatefulWidget {
  const MobileScannerCameraViewport({
    super.key,
    required this.onBarcodeDetected,
    required this.torchEnabled,
    required this.active,
  });

  final ValueChanged<String> onBarcodeDetected;
  final bool torchEnabled;
  final bool active;

  @override
  State<MobileScannerCameraViewport> createState() =>
      _MobileScannerCameraViewportState();
}

class _MobileScannerCameraViewportState
    extends State<MobileScannerCameraViewport> {
  late final MobileScannerController _controller;
  bool _lastTorchState = false;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.upcA,
        BarcodeFormat.upcE,
        BarcodeFormat.code128,
        BarcodeFormat.qrCode,
        BarcodeFormat.dataMatrix,
      ],
    );
  }

  void _applyZoomSafely(double scale) {
    try {
      _controller.setZoomScale(scale).catchError((_) {});
    } catch (_) {
      // Web PWA veya zoom desteklemeyen cihazlarda sessizce yoksay.
    }
  }

  void _toggleZoom() {
    setState(() => _isZoomed = !_isZoomed);
    _applyZoomSafely(_isZoomed ? 0.5 : 0.0);
  }

  @override
  void didUpdateWidget(covariant MobileScannerCameraViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.torchEnabled != _lastTorchState && widget.active) {
      _lastTorchState = widget.torchEnabled;
      _controller.toggleTorch().catchError((_) {});
    }
    if (widget.active != oldWidget.active) {
      if (widget.active) {
        _controller
            .start()
            .then((_) {
              if (mounted && _isZoomed) {
                _applyZoomSafely(0.5);
              }
            })
            .catchError((_) {});
      } else {
        _controller.stop().catchError((_) {});
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: (capture) {
            if (!widget.active) return;
            for (final barcode in capture.barcodes) {
              final value = barcode.rawValue?.trim();
              if (value != null && value.isNotEmpty) {
                widget.onBarcodeDetected(value);
                break;
              }
            }
          },
          errorBuilder: (context, error) {
            final message = switch (error.errorCode) {
              MobileScannerErrorCode.permissionDenied =>
                'Kamera izni verilmedi. Ayarlardan kamera iznini açabilir veya '
                    'aşağıdan barkodu elle girebilirsin.',
              MobileScannerErrorCode.unsupported =>
                'Bu cihazda canlı kamera tarama desteklenmiyor. '
                    'Barkodu elle girebilir veya INCI metnini yapıştırabilirsin.',
              _ =>
                'Kamera başlatılamadı. Barkodu elle girebilir veya manuel '
                    'içerik analizi yapabilirsin.',
            };

            return Container(
              color: AppColors.softSageSurface,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.no_photography_outlined,
                    color: AppColors.primarySageDark,
                    size: 36,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textPrimary),
                  ),
                ],
              ),
            );
          },
        ),
        Positioned(
          right: 10,
          bottom: 10,
          child: Material(
            color: AppColors.textPrimary.withValues(alpha: 0.68),
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              key: const Key('scanner_zoom_toggle'),
              borderRadius: BorderRadius.circular(20),
              onTap: _toggleZoom,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.zoom_in_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isZoomed ? '2x' : '1x',
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
