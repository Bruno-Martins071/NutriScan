import 'dart:async';
import 'dart:developer' as developer;

import '../../../../core/network/connectivity_status.dart';
import '../../../account/domain/repositories/account_repository.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/local/product_local_datasource.dart';
import '../datasources/remote/open_food_facts_datasource.dart';
import '../datasources/remote/shared_product_datasource.dart';

class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl(
    this._localDataSource,
    this._remoteDataSource,
    this._sharedDataSource,
    this._accountRepository, {
    Future<bool> Function()? isOnline,
  }) : _isOnline = isOnline ?? (() => ConnectivityStatus.isOnline);

  static const Duration _shareTimeout = Duration(seconds: 5);

  final ProductLocalDataSource _localDataSource;
  final OpenFoodFactsDataSource _remoteDataSource;
  final SharedProductDataSource _sharedDataSource;
  final AccountRepository _accountRepository;
  final Future<bool> Function() _isOnline;

  @override
  Future<Product?> findByBarcode(String barcode) async {
    final cached = await _localDataSource.findByBarcode(barcode);
    if (cached != null && _hasIngredients(cached)) return cached;
    if (!await _isOnline()) return cached;

    final fetched = await _fetch(barcode);
    if (fetched == null) return cached;

    await _localDataSource.save(fetched);
    return fetched;
  }

  @override
  Future<void> contribute(Product product) async {
    await _localDataSource.save(product);
    await _share(product);
  }

  Future<Product?> _fetch(String barcode) async {
    final official = await _guarded(
      () => _remoteDataSource.findByBarcode(barcode),
      'Falha ao consultar o Open Food Facts',
    );
    if (official != null && _hasIngredients(official)) return official;

    final shared = await _guarded(
      () => _sharedDataSource.findByBarcode(barcode),
      'Falha ao consultar a base colaborativa',
    );
    return shared != null && _hasIngredients(shared) ? shared : official;
  }

  Future<void> _share(Product product) async {
    final contributorId = await _accountRepository.signIn();
    if (contributorId == null) return;

    await _guarded(
      () => _sharedDataSource
          .save(product, contributorId: contributorId)
          .timeout(_shareTimeout),
      'Falha ao compartilhar o produto',
    );
  }

  Future<T?> _guarded<T>(Future<T?> Function() action, String message) async {
    try {
      return await action();
    } catch (error, stackTrace) {
      developer.log(
        message,
        name: 'ProductRepositoryImpl',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  bool _hasIngredients(Product product) =>
      product.ingredientsText.trim().isNotEmpty;
}
