import 'package:flutter_test/flutter_test.dart';
import 'package:skinsafe/domain/services/barcode_payload_parser.dart';

void main() {
  group('BarcodePayloadParser', () {
    test('extracts EAN-13 from parenthesized and raw GS1 DataMatrix/QR', () {
      final parenthesized = BarcodePayloadParser.parse(
        '(01)0868012545676917270601',
      );
      expect(parenthesized.kind, BarcodePayloadKind.gs1Gtin);
      expect(parenthesized.isUsable, isTrue);
      expect(parenthesized.primaryBarcode, '8680125456769');
      expect(
        parenthesized.lookupCandidates,
        containsAll(['8680125456769', '08680125456769']),
      );

      final rawGs1 = BarcodePayloadParser.parse(
        ']d2010868012545676917270601\u001D10ABC123',
      );
      expect(rawGs1.kind, BarcodePayloadKind.gs1Gtin);
      expect(rawGs1.primaryBarcode, '8680125456769');
    });

    test('normalizes UPC-A (12) and 0-prefixed EAN-13 (13) equivalents', () {
      final upc = BarcodePayloadParser.parse('036000291452');
      expect(upc.kind, BarcodePayloadKind.retailBarcode);
      expect(upc.primaryBarcode, '036000291452');
      expect(upc.lookupCandidates, ['036000291452', '0036000291452']);

      final ean = BarcodePayloadParser.parse('0036000291452');
      expect(ean.kind, BarcodePayloadKind.retailBarcode);
      expect(ean.primaryBarcode, '0036000291452');
      expect(ean.lookupCandidates, ['0036000291452', '036000291452']);

      final spaced = BarcodePayloadParser.parse('8680-125 456 769');
      expect(spaced.primaryBarcode, '8680125456769');
    });

    test(
      'extracts barcode from GS1 Digital Link and URL containing EAN-13',
      () {
        final digitalLink = BarcodePayloadParser.parse(
          'https://id.gs1.org/01/08680125456769/10/LOT42',
        );
        expect(digitalLink.kind, BarcodePayloadKind.urlBarcode);
        expect(digitalLink.primaryBarcode, '8680125456769');

        final urlWithEan = BarcodePayloadParser.parse(
          'https://example.com/product?ean=3337875597197',
        );
        expect(urlWithEan.kind, BarcodePayloadKind.urlBarcode);
        expect(urlWithEan.primaryBarcode, '3337875597197');
      },
    );

    test('classifies non-barcode web/text QR as unsupportedQr and short text as invalid', () {
      final webQr = BarcodePayloadParser.parse('https://example.com/promo');
      expect(webQr.kind, BarcodePayloadKind.unsupportedQr);
      expect(webQr.isUnsupportedQr, isTrue);
      expect(webQr.isUsable, isFalse);

      final textQr = BarcodePayloadParser.parse('WIFI:T:WPA;S:Salon;P:1234;;');
      expect(textQr.kind, BarcodePayloadKind.unsupportedQr);
      expect(textQr.isUnsupportedQr, isTrue);

      final empty = BarcodePayloadParser.parse('  ');
      expect(empty.kind, BarcodePayloadKind.invalid);
    });
  });
}
