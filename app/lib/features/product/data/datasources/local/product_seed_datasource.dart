import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../domain/entities/product.dart';
import '../../models/product_model.dart';

typedef ProductSeed = ({String version, List<Product> products});

/// Base de produtos embutida no app (F03/F08), gerada por
/// `tool/generate_product_seed.dart` a partir do Open Food Facts.
class ProductSeedDataSource {
  ProductSeedDataSource({Future<String> Function()? loadJson})
    : _loadJson = loadJson ?? (() => rootBundle.loadString(assetPath));

  static const String assetPath = 'assets/data/products_seed.json';

  final Future<String> Function() _loadJson;

  Future<ProductSeed> load() async {
    final json = jsonDecode(await _loadJson()) as Map<String, dynamic>;
    final products = (json['products'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .where(_isUsable)
        .map(ProductModel.fromJson)
        .toList();
    return (version: json['version'] as String, products: products);
  }

  static bool _isUsable(Map<String, dynamic> json) {
    final barcode = json['barcode'];
    final ingredients = json['ingredientsText'];
    return barcode is String &&
        barcode.isNotEmpty &&
        ingredients is String &&
        ingredients.trim().isNotEmpty;
  }
}
