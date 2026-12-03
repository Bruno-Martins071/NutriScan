import '../../../product/domain/entities/product.dart';
import '../../../product/domain/repositories/product_repository.dart';
import 'check_barcode_allergens.dart';

typedef IngredientsSubmission = Future<BarcodeCheck> Function({
  required String barcode,
  required String name,
  required String brand,
  required String ingredientsText,
});

class ContributeProductIngredients {
  ContributeProductIngredients(
    this._productRepository,
    this._checkBarcodeAllergens,
  );

  final ProductRepository _productRepository;
  final CheckBarcodeAllergens _checkBarcodeAllergens;

  Future<BarcodeCheck> call({
    required String barcode,
    required String name,
    required String brand,
    required String ingredientsText,
  }) async {
    final product = Product(
      barcode: barcode.trim(),
      name: name.trim(),
      brand: brand.trim(),
      ingredientsText: ingredientsText.trim(),
      source: ProductSource.typedByUser,
    );
    // Sem código não há como guardar nem compartilhar: só analisa.
    if (product.barcode.isEmpty) {
      return _checkBarcodeAllergens.checkProduct(product);
    }
    await _productRepository.contribute(product);
    return _checkBarcodeAllergens(product.barcode);
  }
}
