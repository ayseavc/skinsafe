import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ingredient_ocr_service_stub.dart'
    if (dart.library.io) 'ingredient_ocr_service_io.dart'
    as impl;

/// OCR için fotoğraf kaynağı.
enum OcrImageSource { camera, gallery }

/// OCR okuma işleminin sonuç durumu.
enum OcrReadStatus {
  success,
  cancelled,
  noTextFound,
  unsupportedPlatform,
  error,
}

/// OCR tarama sonucu.
class OcrReadResult {
  const OcrReadResult({
    required this.status,
    this.extractedText = '',
    this.message,
  });

  final OcrReadStatus status;
  final String extractedText;
  final String? message;

  bool get isSuccess =>
      status == OcrReadStatus.success && extractedText.trim().isNotEmpty;
}

/// Cihaz içi OCR servis arayüzü.
abstract interface class IngredientOcrService {
  Future<OcrReadResult> scanIngredients(OcrImageSource source);
}

/// Platforma uygun (native ML Kit veya Web stub) OCR servis provider'ı.
final ingredientOcrServiceProvider = Provider<IngredientOcrService>(
  (ref) => impl.createIngredientOcrService(),
);
