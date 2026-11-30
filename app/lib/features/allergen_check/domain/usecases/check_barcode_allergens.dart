import '../../../product/domain/entities/product.dart';
import '../../../product/domain/repositories/product_repository.dart';
import '../entities/allergen_check_result.dart';
import 'check_product_allergens.dart';

class CheckBarcodeAllergens {
  CheckBarcodeAllergens(this._productRepository, this._checkProductAllergens);

  final ProductRepository _productRepository;
  final CheckProductAllergens _checkProductAllergens;

  Future<({Product? product, AllergenCheckResult result})> call(
    String barcode,
  ) async {
    final product = await _productRepository.findByBarcode(barcode);
    final result = await _checkProductAllergens(product);
    return (product: product, result: result);
  }
}
