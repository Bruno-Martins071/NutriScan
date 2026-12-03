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
      source: ProductSource.fromCode(map['source']),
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
      'source': product.source.code,
    };
  }

  static Product fromOpenFoodFacts(String barcode, Map<String, dynamic> json) {
    final portuguese = (json['ingredients_text_pt'] as String?) ?? '';
    final original = json['lang'] == 'pt'
        ? (json['ingredients_text'] as String?) ?? ''
        : '';

    return Product(
      barcode: barcode,
      name: _firstFilled(json, _nameFields),
      brand: (json['brands'] as String?) ?? '',
      ingredientsText: portuguese.trim().isNotEmpty ? portuguese : original,
      allergenTags: _tags(json['allergens_tags']),
      traceTags: _tags(json['traces_tags']),
      source: ProductSource.official,
    );
  }

  static Product fromFirestore(String barcode, Map<String, dynamic> data) {
    return Product(
      barcode: barcode,
      name: (data['name'] as String?) ?? '',
      brand: (data['brand'] as String?) ?? '',
      ingredientsText: (data['ingredientsText'] as String?) ?? '',
      allergenTags: _tags(data['allergenTags']),
      traceTags: _tags(data['traceTags']),
      // Quem lê a base colaborativa não sabe se a lista confere com o rótulo.
      source: ProductSource.community,
    );
  }

  static Map<String, Object?> toFirestore(Product product) {
    return {
      'barcode': product.barcode,
      'name': product.name,
      'brand': product.brand,
      'ingredientsText': product.ingredientsText,
      'allergenTags': product.allergenTags,
      'traceTags': product.traceTags,
    };
  }

  /// Formato da base embutida em `assets/data/products_seed.json`, que é uma
  /// cópia do Open Food Facts.
  static Product fromJson(Map<String, dynamic> json) {
    return Product(
      barcode: json['barcode'] as String,
      name: (json['name'] as String?) ?? '',
      brand: (json['brand'] as String?) ?? '',
      ingredientsText: (json['ingredientsText'] as String?) ?? '',
      allergenTags: _tags(json['allergenTags']),
      traceTags: _tags(json['traceTags']),
      source: ProductSource.official,
    );
  }

  static Map<String, Object?> toJson(Product product) => toFirestore(product);

  static const List<String> _nameFields = [
    'product_name_pt',
    'product_name',
    'product_name_en',
    'generic_name_pt',
    'generic_name',
  ];

  static String _firstFilled(Map<String, dynamic> json, List<String> fields) {
    for (final field in fields) {
      final value = json[field];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }

  static List<String> _tags(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];

  static List<String> _splitTags(String value) =>
      value.isEmpty ? const [] : value.split(',');
}
