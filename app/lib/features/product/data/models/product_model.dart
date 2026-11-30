import '../../domain/entities/product.dart';

abstract final class ProductModel {
  static Product fromMap(Map<String, Object?> map) {
    return Product(
      barcode: map['barcode'] as String,
      name: map['name'] as String,
      brand: map['brand'] as String,
      ingredientsText: map['ingredients_text'] as String,
      allergenTags: _splitTags(map['allergen_tags'] as String),
      traceTags: _splitTags(map['trace_tags'] as String),
    );
  }

  static Map<String, Object?> toMap(Product product) {
    return {
      'barcode': product.barcode,
      'name': product.name,
      'brand': product.brand,
      'ingredients_text': product.ingredientsText,
      'allergen_tags': product.allergenTags.join(','),
      'trace_tags': product.traceTags.join(','),
    };
  }

  static Product fromOpenFoodFacts(String barcode, Map<String, dynamic> json) {
    final portuguese = (json['ingredients_text_pt'] as String?) ?? '';
    final original = json['lang'] == 'pt'
        ? (json['ingredients_text'] as String?) ?? ''
        : '';

    return Product(
      barcode: barcode,
      name: (json['product_name'] as String?) ?? '',
      brand: (json['brands'] as String?) ?? '',
      ingredientsText: portuguese.trim().isNotEmpty ? portuguese : original,
      allergenTags: _tags(json['allergens_tags']),
      traceTags: _tags(json['traces_tags']),
    );
  }

  static List<String> _tags(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];

  static List<String> _splitTags(String value) =>
      value.isEmpty ? const [] : value.split(',');
}
