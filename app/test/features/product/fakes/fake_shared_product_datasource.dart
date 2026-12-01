import 'package:nutriscan/features/product/data/datasources/remote/shared_product_datasource.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';

class FakeSharedProductDataSource implements SharedProductDataSource {
  FakeSharedProductDataSource({List<Product> products = const []})
    : stored = {for (final product in products) product.barcode: product};

  final Map<String, Product> stored;
  final Map<String, String> contributors = {};
  bool fail = false;

  @override
  Future<Product?> findByBarcode(String barcode) async {
    if (fail) throw StateError('base colaborativa fora do ar');
    return stored[barcode];
  }

  @override
  Future<void> save(Product product, {required String contributorId}) async {
    if (fail) throw StateError('base colaborativa fora do ar');
    stored[product.barcode] = product;
    contributors[product.barcode] = contributorId;
  }
}
