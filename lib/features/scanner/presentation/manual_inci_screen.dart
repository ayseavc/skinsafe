import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/product.dart';
import '../../../domain/models/scan_history_entry.dart';
import '../../../domain/models/user_skin_profile.dart';
import '../../../domain/services/barcode_payload_parser.dart';
import '../../analysis/presentation/product_analysis_screen.dart';
import '../../home/application/home_providers.dart';
import '../../profile/application/profile_controller.dart';
import '../application/ingredient_ocr_service.dart';

/// Barkod bulunamadığında veya barkodsuz ürünler için manuel INCI analiz ekranı.
class ManualInciScreen extends ConsumerStatefulWidget {
  const ManualInciScreen({
    super.key,
    this.initialBarcode = '',
    this.initialName = '',
    this.initialBrand = '',
    this.notFoundMessage,
  });

  final String initialBarcode;
  final String initialName;
  final String initialBrand;
  final String? notFoundMessage;

  @override
  ConsumerState<ManualInciScreen> createState() => _ManualInciScreenState();
}

class _ManualInciScreenState extends ConsumerState<ManualInciScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _brandController;
  late final TextEditingController _barcodeController;
  final TextEditingController _ingredientsController = TextEditingController();

  String? _validationError;
  String? _ocrMessage;
  bool _ocrMessageIsError = false;
  bool _isReadingOcr = false;
  bool _isAnalyzing = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _brandController = TextEditingController(text: widget.initialBrand);
    _barcodeController = TextEditingController(text: widget.initialBarcode);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _barcodeController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  Future<void> _scanWithOcr(OcrImageSource source) async {
    if (_isReadingOcr || _isAnalyzing) return;
    setState(() {
      _isReadingOcr = true;
      _ocrMessage = null;
      _ocrMessageIsError = false;
      _validationError = null;
    });

    final ocrResult = await ref
        .read(ingredientOcrServiceProvider)
        .scanIngredients(source);

    if (!mounted) return;
    setState(() {
      _isReadingOcr = false;
      if (ocrResult.isSuccess) {
        _ingredientsController.text = ocrResult.extractedText;
        _ocrMessage = ocrResult.message;
        _ocrMessageIsError = false;
      } else if (ocrResult.status == OcrReadStatus.cancelled) {
        _ocrMessage = null;
      } else {
        _ocrMessage = ocrResult.message;
        _ocrMessageIsError = true;
      }
    });
  }

  Future<void> _analyze() async {
    final rawIngredients = _ingredientsController.text.trim();
    if (rawIngredients.isEmpty) {
      setState(() {
        _validationError = 'Lütfen ürünün INCI içerik listesini yapıştır.';
      });
      return;
    }

    setState(() {
      _validationError = null;
      _isAnalyzing = true;
    });

    final parser = ref.read(inciParserProvider);
    final engine = ref.read(skinAnalysisEngineProvider);
    final dictionaryRepo = ref.read(ingredientRepositoryProvider);
    final profile = await ref
        .read(userProfileProvider.future)
        .catchError((_) => UserSkinProfile.defaultProfile);

    final rawBarcode = _barcodeController.text.trim();
    final parsedBarcode = rawBarcode.isEmpty
        ? null
        : BarcodePayloadParser.parse(rawBarcode);
    final normalizedBarcode = (parsedBarcode != null && parsedBarcode.isUsable)
        ? parsedBarcode.primaryBarcode!
        : rawBarcode;
    final now = DateTime.now();
    final cacheKey = normalizedBarcode.isNotEmpty
        ? normalizedBarcode
        : 'manual_${now.microsecondsSinceEpoch}';

    final product = Product(
      barcode: normalizedBarcode,
      name: _nameController.text.trim().isEmpty
          ? 'Manuel Analiz Ürünü'
          : _nameController.text.trim(),
      brand: _brandController.text.trim().isEmpty
          ? 'Belirtilmedi'
          : _brandController.text.trim(),
      category: 'Cilt Bakımı',
      rawIngredientsText: rawIngredients,
      ingredientNames: parser.parse(rawIngredients),
      source: ProductSource.manual,
    );

    final result = engine.analyze(
      product: product,
      profile: profile,
      dictionary: dictionaryRepo.getAll(),
      dictionaryIndex: dictionaryRepo.dictionaryIndex,
    );

    await ref
        .read(cachedProductRepositoryProvider)
        .saveProduct(product, overrideKey: cacheKey);
    if (normalizedBarcode.isNotEmpty) {
      ref.read(productRepositoryProvider).addOrCacheProduct(product);
    }

    await ref
        .read(scanHistoryRepositoryProvider)
        .addEntry(
          ScanHistoryEntry(
            id: 'scan_${now.microsecondsSinceEpoch}',
            barcode: product.barcode,
            productName: product.name,
            brand: product.brand,
            compatibilityScore: result.compatibilityScore,
            verdict: result.verdict,
            scannedAt: now,
            cacheKey: cacheKey,
          ),
        );
    ref.invalidate(scanHistoryProvider);

    if (!mounted) return;
    setState(() => _isAnalyzing = false);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ProductAnalysisScreen(result: result),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Manuel İçerik Analizi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.notFoundMessage != null) ...[
              Card(
                color: AppColors.cautionSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: AppColors.caution.withValues(alpha: 0.35),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.caution,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.notFoundMessage!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              'Ürün ambalajındaki INCI içerik listesini yapıştırarak veya '
              'fotoğrafını çekerek anında cilt uyumluluk analizi yapabilirsin.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            Card(
              color: AppColors.softSageSurface,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.document_scanner_outlined,
                          color: AppColors.primarySageDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Fotoğraftan İçindekiler Oku (OCR)',
                            style: textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: (_isReadingOcr || _isAnalyzing)
                          ? null
                          : () => _scanWithOcr(OcrImageSource.camera),
                      icon: _isReadingOcr
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.photo_camera_outlined),
                      label: Text(
                        _isReadingOcr
                            ? 'Metin Okunuyor...'
                            : 'İçindekiler Fotoğrafı Çek (OCR)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: (_isReadingOcr || _isAnalyzing)
                          ? null
                          : () => _scanWithOcr(OcrImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galeriden Seç'),
                    ),
                    if (_ocrMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _ocrMessage!,
                        style: textTheme.bodySmall?.copyWith(
                          color: _ocrMessageIsError
                              ? AppColors.caution
                              : AppColors.primarySageDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Ürün Adı (isteğe bağlı)',
                hintText: 'Örn: Nemlendirici Jel Krem',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _brandController,
              decoration: const InputDecoration(
                labelText: 'Marka (isteğe bağlı)',
                hintText: 'Örn: PureSkin',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _barcodeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Barkod (isteğe bağlı)',
                hintText: 'Örn: 8680125456769',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _ingredientsController,
              minLines: 5,
              maxLines: 10,
              decoration: InputDecoration(
                labelText: 'İçerik Listesi (INCI)',
                hintText:
                    'Örn: Aqua, Glycerin, Niacinamide, Parfum (Fragrance)...',
                alignLabelWithHint: true,
                errorText: _validationError,
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _isAnalyzing ? null : _analyze,
              icon: const Icon(Icons.science_outlined),
              label: Text(
                _isAnalyzing ? 'Analiz Ediliyor...' : 'İçeriği Analiz Et',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
