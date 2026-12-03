import 'dart:developer' as developer;

import '../../../history/domain/usecases/record_scan.dart';
import '../../../product/domain/entities/product.dart';
import '../../../product/domain/repositories/product_repository.dart';
import '../entities/allergen_check_result.dart';
import 'check_product_allergens.dart';

typedef BarcodeCheck = ({Product? product, AllergenCheckResult result});

class CheckBarcodeAllergens {
  CheckBarcodeAllergens(
    this._productRepository,
    this._checkProductAllergens,
    this._recordScan,
  );

  final ProductRepository _productRepository;
  final CheckProductAllergens _checkProductAllergens;
  final RecordScan _recordScan;

  Future<BarcodeCheck> call(String barcode) async {
    final product = await _productRepository.findByBarcode(barcode);
    final result = await _checkProductAllergens(product);
    await _record(product, result);
    return (product: product, result: result);
  }

  Future<void> _record(Product? product, AllergenCheckResult result) async {
    try {
      await _recordScan(product: product, result: result);
    } catch (error, stackTrace) {
      developer.log(
        'Falha ao registrar a leitura no histórico',
        name: 'CheckBarcodeAllergens',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
