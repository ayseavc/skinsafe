import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../../domain/services/ocr_ingredient_extractor.dart';
import 'ingredient_ocr_service.dart';

/// Android ve iOS için cihaz içi Google ML Kit Latin OCR implementasyonu.
class _NativeIngredientOcrService implements IngredientOcrService {
  _NativeIngredientOcrService({
    ImagePicker? picker,
    OcrIngredientExtractor? extractor,
  }) : _picker = picker ?? ImagePicker(),
       _extractor = extractor ?? const OcrIngredientExtractor();

  final ImagePicker _picker;
  final OcrIngredientExtractor _extractor;

  @override
  Future<OcrReadResult> scanIngredients(OcrImageSource source) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return const OcrReadResult(
        status: OcrReadStatus.unsupportedPlatform,
        message:
            'Fotoğraftan otomatik okuma Android/iOS uygulamasında çalışır; '
            'içerik metnini aşağıya yapıştırabilirsiniz.',
      );
    }

    XFile? file;
    try {
      file = await _picker.pickImage(
        source: source == OcrImageSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        imageQuality: 90,
      );
    } catch (_) {
      return const OcrReadResult(
        status: OcrReadStatus.error,
        message:
            'Kamera veya galeri açılamadı. İzinleri kontrol edebilir veya '
            'içerik metnini aşağıya yapıştırabilirsin.',
      );
    }

    if (file == null) {
      return const OcrReadResult(status: OcrReadStatus.cancelled);
    }

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(file.path);
      final recognized = await recognizer.processImage(inputImage);
      final extracted = _extractor.extract(recognized.text);
      if (extracted.isEmpty) {
        return const OcrReadResult(
          status: OcrReadStatus.noTextFound,
          message:
              'Fotoğrafta okunabilir bir içerik listesi bulunamadı. Daha net ve '
              'aydınlık bir fotoğrafla tekrar deneyebilirsin.',
        );
      }
      return OcrReadResult(
        status: OcrReadStatus.success,
        extractedText: extracted,
        message:
            'Metin fotoğraftan okundu. Analiz etmeden önce gerekirse '
            'düzenleyebilirsin.',
      );
    } catch (_) {
      return const OcrReadResult(
        status: OcrReadStatus.error,
        message:
            'Fotoğraftaki metin okunurken bir sorun oluştu. Tekrar deneyebilir '
            'veya içeriği elle yapıştırabilirsin.',
      );
    } finally {
      await recognizer.close();
    }
  }
}

IngredientOcrService createIngredientOcrService() =>
    _NativeIngredientOcrService();
