class Product {
  const Product({
    required this.barcode,
    this.name = '',
    this.brand = '',
    this.ingredientsText = '',
    this.allergenTags = const [],
    this.traceTags = const [],
  });

  final String barcode;
  final String name;
  final String brand;
  final String ingredientsText;
  final List<String> allergenTags;
  final List<String> traceTags;
}
