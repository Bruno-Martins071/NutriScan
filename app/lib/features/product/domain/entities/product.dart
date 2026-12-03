/// De onde vieram os ingredientes e alergênicos do produto (RNF16).
enum ProductSource {
  /// Open Food Facts, inclusive a base embutida gerada a partir dele.
  official('official', trust: 2),

  /// Digitado neste aparelho, por quem está com o rótulo na mão.
  typedByUser('typed_by_user', trust: 1),

  /// Base colaborativa: digitado por outra pessoa e sem conferência.
  community('community', trust: 0);

  const ProductSource(this.code, {required this.trust});

  /// Valor gravado no banco local.
  final String code;

  /// Quanto maior, mais confiável. Decide qual lista vale quando há duas.
  final int trust;

  /// Origem desconhecida conta como a menos confiável.
  static ProductSource fromCode(Object? code) => ProductSource.values
      .firstWhere((source) => source.code == code, orElse: () => community);
}

class Product {
  const Product({
    required this.barcode,
    this.name = '',
    this.brand = '',
    this.ingredientsText = '',
    this.allergenTags = const [],
    this.traceTags = const [],
    this.source = ProductSource.official,
  });

  final String barcode;
  final String name;
  final String brand;
  final String ingredientsText;
  final List<String> allergenTags;
  final List<String> traceTags;
  final ProductSource source;

  Product withSource(ProductSource source) => Product(
    barcode: barcode,
    name: name,
    brand: brand,
    ingredientsText: ingredientsText,
    allergenTags: allergenTags,
    traceTags: traceTags,
    source: source,
  );
}
