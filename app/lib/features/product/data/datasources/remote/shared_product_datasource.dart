import '../../../domain/entities/product.dart';

abstract interface class SharedProductDataSource {
  Future<Product?> findByBarcode(String barcode);

  Future<void> save(Product product, {required String contributorId});
}
