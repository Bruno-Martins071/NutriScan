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
    await _productRepository.contribute(
      Product(
        barcode: barcode,
        name: name.trim(),
        brand: brand.trim(),
        ingredientsText: ingredientsText.trim(),
      ),
    );
    return _checkBarcodeAllergens(barcode);
  }
}
