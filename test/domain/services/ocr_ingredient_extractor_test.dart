import 'package:flutter_test/flutter_test.dart';
import 'package:skinsafe/domain/services/ocr_ingredient_extractor.dart';

void main() {
  const extractor = OcrIngredientExtractor();

  group('OcrIngredientExtractor', () {
    test('extracts INCI block from noisy Turkish/English packaging text and joins hyphenated wraps', () {
      const rawOcr = '''
Dermatolojik olarak test edilmiştir.
Günlük Nemlendirici Jel Krem
Ingredients / İçindekiler:
Aqua, Glycerin, Niacina-
mide, Xanthan Gum, Citric Acid,
Ethylhexylglycerin, Sodium Benzoate.
50 ml
Kullanım: Sabah ve akşam temiz cilde uygulayın.
Menşei: Türkiye
www.example.com
''';

      final extracted = extractor.extract(rawOcr);
      expect(extracted, contains('Aqua, Glycerin, Niacinamide'));
      expect(extracted, contains('Xanthan Gum, Citric Acid'));
      expect(extracted, contains('Ethylhexylglycerin, Sodium Benzoate'));
      expect(extracted, isNot(contains('Dermatolojik')));
      expect(extracted, isNot(contains('Kullanım')));
      expect(extracted, isNot(contains('Menşei')));
      expect(extracted, isNot(contains('www.example.com')));
      expect(extracted, isNot(contains('50 ml')));
    });

    test('strips English Directions and Made in footer lines', () {
      const rawOcr = '''
INCI: Aqua, Propanediol, Carbomer, Panthenol
Directions: Apply evenly to face.
Made in France
12M
''';

      final extracted = extractor.extract(rawOcr);
      expect(extracted, 'Aqua, Propanediol, Carbomer, Panthenol');
    });

    test('returns empty string for empty or whitespace input', () {
      expect(extractor.extract('   \n\t  '), isEmpty);
    });
  });
}
