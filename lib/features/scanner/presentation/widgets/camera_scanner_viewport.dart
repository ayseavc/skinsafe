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
      ],
    );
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
        _controller.start().catchError((_) {});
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
    return MobileScanner(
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
    );
  }
}
