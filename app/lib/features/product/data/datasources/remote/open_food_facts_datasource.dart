import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/entities/product.dart';
import '../../models/product_model.dart';

class OpenFoodFactsDataSource {
  OpenFoodFactsDataSource({http.Client? client})
    : _client = client ?? http.Client();

  static const String _host = 'world.openfoodfacts.org';
  static const String _fields =
      'product_name,product_name_pt,product_name_en,generic_name_pt,'
      'generic_name,brands,lang,ingredients_text,ingredients_text_pt,'
      'allergens_tags,traces_tags';
  // RNF07: sem cache, a pessoa espera por esta consulta no corredor.
  static const Duration _timeout = Duration(seconds: 4);

  final http.Client _client;

  Future<({Product product, bool hasDeclaredTags})?> findByBarcode(
    String barcode,
  ) async {
    final uri = Uri.https(_host, '/api/v2/product/$barcode', {
      'fields': _fields,
    });
    final response = await _client
        .get(uri, headers: {'User-Agent': 'NutriScan/1.0.0'})
        .timeout(_timeout);
    if (response.statusCode != 200) return null;

    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map<String, dynamic> || body['status'] != 1) return null;

    final product = body['product'];
    if (product is! Map<String, dynamic>) return null;
    return (
      product: ProductModel.fromOpenFoodFacts(barcode, product),
      hasDeclaredTags: ['allergens_tags', 'traces_tags'].every(
        (key) =>
            product[key] is List &&
            (product[key] as List).every((tag) => tag is String),
      ),
    );
  }
}
