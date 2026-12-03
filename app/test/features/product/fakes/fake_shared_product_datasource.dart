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
    final product = stored[barcode];
    // Como o Firestore: tudo o que vem da base colaborativa é "community".
    return product == null
        ? null
        : Product(
            barcode: product.barcode,
            name: product.name,
            brand: product.brand,
            ingredientsText: product.ingredientsText,
            allergenTags: product.allergenTags,
            traceTags: product.traceTags,
            source: ProductSource.community,
          );
  }

  /// Segue firestore.rules: só quem criou o registro pode alterá-lo.
  @override
  Future<void> save(Product product, {required String contributorId}) async {
    if (fail) throw StateError('base colaborativa fora do ar');
    final owner = contributors[product.barcode];
    if (owner != null && owner != contributorId) {
      throw SharedProductLocked(product.barcode);
    }
    stored[product.barcode] = product;
    contributors[product.barcode] = contributorId;
  }
}
