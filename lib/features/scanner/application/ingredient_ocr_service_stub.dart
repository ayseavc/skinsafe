import 'ingredient_ocr_service.dart';

/// Web ve desteklenmeyen platformlar için güvenli OCR stub implementasyonu.
class _UnsupportedIngredientOcrService implements IngredientOcrService {
  const _UnsupportedIngredientOcrService();

  @override
  Future<OcrReadResult> scanIngredients(OcrImageSource source) async {
    return const OcrReadResult(
      status: OcrReadStatus.unsupportedPlatform,
      message:
          'Fotoğraftan otomatik okuma Android/iOS uygulamasında çalışır; '
          'içerik metnini aşağıya yapıştırabilirsiniz.',
    );
  }
}

IngredientOcrService createIngredientOcrService() =>
    const _UnsupportedIngredientOcrService();
