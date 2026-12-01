import '../entities/product.dart';

abstract interface class ProductRepository {
  Future<Product?> findByBarcode(String barcode);

  Future<void> contribute(Product product);

  Future<void> syncContributions();
}
