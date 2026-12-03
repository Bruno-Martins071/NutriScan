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

  static const _cacheLifetime = Duration(days: 1);
  static const Duration _shareTimeout = Duration(seconds: 5);

  final ProductLocalDataSource _localDataSource;
  final OpenFoodFactsDataSource _remoteDataSource;
  final SharedProductDataSource _sharedDataSource;
  final AccountRepository _accountRepository;
  final Future<bool> Function() _isOnline;
  Future<void> _pendingSync = Future.value();

  @override
  Future<Product?> findByBarcode(String barcode) async {
    final cached = await _localDataSource.findCachedByBarcode(barcode);
    final previous = cached?.product;
    final updatedAt = cached?.updatedAt;
    if (cached != null && cached.pendingShare) return cached.product;
    if (previous != null &&
        _hasIngredients(previous) &&
        updatedAt != null &&
        DateTime.now().difference(updatedAt) < _cacheLifetime) {
      return previous;
    }
    if (!await _isOnline()) return previous;

    final (fetched, canReplace) = await _fetch(barcode);
    if (fetched == null) return previous;

    final product = previous == null || canReplace
        ? fetched
        : _combine(previous, fetched);
    // A consulta inconclusiva n?o renova o prazo de revalida??o.
    await _localDataSource.save(
      product,
      updatedAt: canReplace || previous == null
          ? null
          : updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
    return product;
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

  Future<(Product?, bool)> _fetch(String barcode) async {
    final response = await _guarded(
      () => _remoteDataSource.findByBarcode(barcode),
      'Falha ao consultar o Open Food Facts',
    );
    final official = response?.product;
    if (official != null && _hasIngredients(official)) {
      return (official, response!.hasDeclaredTags);
    }

    final shared = await _guarded(
      () => _sharedDataSource.findByBarcode(barcode),
      'Falha ao consultar a base colaborativa',
    );
    if (official == null) return (shared, false);
    if (shared == null) return (official, false);
    return (_combine(official, shared), false);
  }

  Product _combine(Product official, Product shared) {
    final source = _hasIngredients(shared) ? shared : official;
    return Product(
      barcode: source.barcode,
      name: source.name,
      brand: source.brand,
      ingredientsText: source.ingredientsText,
      allergenTags: {...official.allergenTags, ...shared.allergenTags}.toList(),
      traceTags: {...official.traceTags, ...shared.traceTags}.toList(),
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
