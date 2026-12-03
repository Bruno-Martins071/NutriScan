/// Converte o conteúdo lido pela câmera no código do produto (GTIN), que é a
/// chave da base local, do Open Food Facts e do histórico (RF05/RF06).
///
/// Conteúdos aceitos:
/// - código de barras EAN-13, EAN-8, UPC-A ou UPC-E (só dígitos);
/// - QR Code com os dígitos do GTIN;
/// - QR Code no padrão GS1 Digital Link, o que as embalagens novas usam:
///   `https://id.gs1.org/01/07891000100103` (qualquer domínio, com `/01/`);
/// - QR Code com a string de elementos GS1: `(01)07891000100103` ou
///   `0107891000100103…`.
///
/// Qualquer outro conteúdo, como o site da marca ou uma promoção, não
/// identifica o produto e devolve `null`.
abstract final class ProductCode {
  static final RegExp _digits = RegExp(r'^\d+$');
  static final RegExp _elementString = RegExp(r'^\(?01\)?(\d{14})');
  // Prefixos que alguns leitores mantêm: FNC1 (GS) e o identificador ]Q3.
  static final RegExp _symbologyPrefix = RegExp(r'^(?:\x1d|\]Q\d|\]C1)');

  static String? parse(String raw) {
    final value = raw.trim().replaceFirst(_symbologyPrefix, '');
    if (value.isEmpty) return null;
    // Mais de 14 dígitos só pode ser a string de elementos GS1.
    if (_digits.hasMatch(value) && value.length <= 14) return _normalize(value);
    return _fromDigitalLink(value) ?? _fromElementString(value);
  }

  static String? _fromDigitalLink(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      return null;
    }
    final segments = uri.pathSegments;
    for (var i = 0; i < segments.length - 1; i++) {
      if (segments[i] == '01' && _digits.hasMatch(segments[i + 1])) {
        return _normalize(segments[i + 1]);
      }
    }
    return null;
  }

  static String? _fromElementString(String value) {
    final match = _elementString.firstMatch(value);
    return match == null ? null : _normalize(match.group(1)!);
  }

  /// GTIN-14 com zero à esquerda vira EAN-13, o formato do Open Food Facts.
  static String? _normalize(String gtin) {
    var code = gtin;
    if (code.length == 14 && code.startsWith('0')) code = code.substring(1);

    return switch (code.length) {
      // UPC-E usa outro cálculo de dígito verificador; o leitor já o valida.
      8 => code,
      12 || 13 || 14 => _hasValidCheckDigit(code) ? code : null,
      _ => null,
    };
  }

  /// Dígito verificador GS1 (módulo 10), o mesmo de EAN-8, UPC-A, EAN-13 e
  /// GTIN-14.
  static bool _hasValidCheckDigit(String code) {
    var sum = 0;
    for (var i = code.length - 2, weight = 3; i >= 0; i--) {
      sum += int.parse(code[i]) * weight;
      weight = weight == 3 ? 1 : 3;
    }
    return (10 - sum % 10) % 10 == int.parse(code[code.length - 1]);
  }
}
