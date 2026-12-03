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

  /// Com [record] falso a análise não vira uma nova leitura no histórico:
  /// é o caso de reabrir um item do próprio histórico.
  Future<BarcodeCheck> call(String barcode, {bool record = true}) async {
    final product = await _productRepository.findByBarcode(barcode);
    final result = await _checkProductAllergens(product);
    if (record) await _record(product, result);
    return (product: product, result: result);
  }

  /// Analisa um produto que não veio da base, como ingredientes digitados
  /// sem código de barras, e registra a leitura no histórico.
  Future<BarcodeCheck> checkProduct(Product product) async {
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
