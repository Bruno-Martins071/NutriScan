import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/product/domain/entities/product_code.dart';

void main() {
  group('código de barras', () {
    test('EAN-13, EAN-8 e UPC-A passam como foram lidos', () {
      expect(ProductCode.parse('7891000100103'), '7891000100103');
      expect(ProductCode.parse('96385074'), '96385074');
      expect(ProductCode.parse('036000291452'), '036000291452');
    });

    test('ignora espaços nas pontas', () {
      expect(ProductCode.parse(' 7891000100103\n'), '7891000100103');
    });

    test('recusa dígito verificador errado e tamanho inválido', () {
      expect(ProductCode.parse('7891000100104'), isNull);
      expect(ProductCode.parse('789100'), isNull);
      expect(ProductCode.parse('789100010010312345'), isNull);
      expect(ProductCode.parse(''), isNull);
    });
  });

  group('QR Code', () {
    test('GTIN-14 com zero à esquerda vira EAN-13', () {
      expect(ProductCode.parse('07891000100103'), '7891000100103');
    });

    test('GS1 Digital Link de qualquer domínio', () {
      expect(
        ProductCode.parse('https://id.gs1.org/01/07891000100103'),
        '7891000100103',
      );
      expect(
        ProductCode.parse(
          'https://qr.marca.com.br/01/07891000100103/10/LOTE1?17=261231',
        ),
        '7891000100103',
      );
    });

    test('string de elementos GS1, com ou sem parênteses', () {
      expect(ProductCode.parse('(01)07891000100103'), '7891000100103');
      expect(ProductCode.parse('010789100010010317261231'), '7891000100103');
      expect(ProductCode.parse('\x1d0107891000100103'), '7891000100103');
    });

    test('site, texto ou link sem GTIN não identificam produto', () {
      expect(ProductCode.parse('https://www.nestle.com.br/promocao'), isNull);
      expect(ProductCode.parse('https://id.gs1.org/01/123'), isNull);
      expect(ProductCode.parse('ftp://x/01/07891000100103'), isNull);
      expect(ProductCode.parse('Cupom de desconto 10%'), isNull);
      expect(ProductCode.parse('(01)07891000100104'), isNull);
    });
  });
}
