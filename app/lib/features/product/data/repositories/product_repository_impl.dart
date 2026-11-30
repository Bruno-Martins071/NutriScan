import '../../../../core/network/connectivity_status.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/local/product_local_datasource.dart';
import '../datasources/remote/open_food_facts_datasource.dart';

class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl(
    this._localDataSource,
    this._remoteDataSource, {
    Future<bool> Function()? isOnline,
  }) : _isOnline = isOnline ?? (() => ConnectivityStatus.isOnline);

  final ProductLocalDataSource _localDataSource;
  final OpenFoodFactsDataSource _remoteDataSource;
  final Future<bool> Function() _isOnline;

  @override
  Future<Product?> findByBarcode(String barcode) async {
    final cached = await _localDataSource.findByBarcode(barcode);
    if (cached != null && cached.ingredientsText.trim().isNotEmpty) {
      return cached;
    }
    if (!await _isOnline()) return cached;

    final Product? fetched;
    try {
      fetched = await _remoteDataSource.findByBarcode(barcode);
    } on Exception {
      return cached;
    }
    if (fetched == null) return cached;

    await _localDataSource.save(fetched);
    return fetched;
  }
}
