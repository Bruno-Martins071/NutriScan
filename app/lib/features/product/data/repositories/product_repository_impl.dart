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
  Future<void> _pendingSync = Future.value();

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
    await _localDataSource.save(product, pendingShare: true);
    unawaited(syncContributions());
  }

  @override
  Future<void> syncContributions() {
    return _pendingSync = _pendingSync.then((_) => _sharePending());
  }

  Future<void> _sharePending() async {
    try {
      final pending = await _localDataSource.findPendingShare();
      if (pending.isEmpty) return;

      final contributorId = await _accountRepository.signIn();
      if (contributorId == null) return;

      for (final product in pending) {
        await _sharedDataSource
            .save(product, contributorId: contributorId)
            .timeout(_shareTimeout);
        await _localDataSource.markShared(product);
      }
    } catch (error, stackTrace) {
      developer.log(
        'Falha ao compartilhar os produtos pendentes',
        name: 'ProductRepositoryImpl',
        error: error,
        stackTrace: stackTrace,
      );
    }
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
