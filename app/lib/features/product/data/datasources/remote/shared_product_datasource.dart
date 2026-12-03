import '../../../domain/entities/product.dart';

abstract interface class SharedProductDataSource {
  Future<Product?> findByBarcode(String barcode);

  /// Lança [SharedProductLocked] quando outra pessoa já criou o registro
  /// deste código: só quem criou pode alterá-lo (RNF16).
  Future<void> save(Product product, {required String contributorId});
}

class SharedProductLocked implements Exception {
  const SharedProductLocked(this.barcode);

  final String barcode;

  @override
  String toString() => 'SharedProductLocked($barcode)';
}
