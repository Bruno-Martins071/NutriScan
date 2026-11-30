import '../entities/product.dart';

abstract interface class ProductRepository {
  Future<Product?> findByBarcode(String barcode);
}
