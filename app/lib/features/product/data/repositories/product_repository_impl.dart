import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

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
  final Set<String> _refreshing = {};
  Future<void> _pendingRefreshes = Future.value();

  @override
  Future<Product?> findByBarcode(String barcode) async {
    final cached = await _localDataSource.findCachedByBarcode(barcode);
    final previous = cached?.product;
    if (cached != null && cached.pendingShare) return previous;

    // RNF07: o que já está no aparelho aparece na hora. Se estiver vencido, a
    // revalidação roda em segundo plano e vale para as próximas leituras.
    if (previous != null && _hasIngredients(previous)) {
      if (_isStale(cached!.updatedAt)) _refreshInBackground(barcode);
      return previous;
    }

    if (!await _isOnline()) return previous;
    return _fetchAndCache(barcode, cached);
  }

  /// Termina quando as revalidações em segundo plano acabarem.
  @visibleForTesting
  Future<void> get pendingRefreshes => _pendingRefreshes;

  bool _isStale(DateTime? updatedAt) =>
      updatedAt == null ||
      DateTime.now().difference(updatedAt) >= _cacheLifetime;

  void _refreshInBackground(String barcode) {
    if (!_refreshing.add(barcode)) return;

    final refresh = () async {
      try {
        if (!await _isOnline()) return;
        // Relê o cache: o usuário pode ter digitado ingredientes nesse meio-tempo.
        final cached = await _localDataSource.findCachedByBarcode(barcode);
        if (cached == null || cached.pendingShare) return;
        await _fetchAndCache(barcode, cached);
      } catch (error, stackTrace) {
        developer.log(
          'Falha ao revalidar o produto $barcode',
          name: 'ProductRepositoryImpl',
          error: error,
          stackTrace: stackTrace,
        );
      } finally {
        _refreshing.remove(barcode);
      }
    }();
    _pendingRefreshes = Future.wait([_pendingRefreshes, refresh]);
  }

  Future<Product?> _fetchAndCache(
    String barcode,
    ({Product product, DateTime? updatedAt, bool pendingShare})? cached,
  ) async {
    final previous = cached?.product;
    final (fetched, canReplace) = await _fetch(barcode);
    if (fetched == null) return previous;

    final product = previous == null || canReplace
        ? fetched
        : _combine(previous, fetched);
    // A consulta inconclusiva não renova o prazo de revalidação.
    await _localDataSource.save(
      product,
      updatedAt: canReplace || previous == null
          ? null
          : cached?.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
    return product;
  }

  @override
  Future<void> contribute(Product product) async {
    // Toda contribuição foi digitada aqui, com o rótulo na mão.
    await _localDataSource.save(
      product.withSource(ProductSource.typedByUser),
      pendingShare: true,
    );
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
        try {
          await _sharedDataSource
              .save(product, contributorId: contributorId)
              .timeout(_shareTimeout);
        } on SharedProductLocked {
          // Outra pessoa já compartilhou este código. A lista digitada aqui
          // continua valendo neste aparelho, mas não substitui a dela.
        }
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

  /// Junta duas versões do produto. A lista de ingredientes vem da fonte
  /// mais confiável que tiver uma (RNF16): o que a pessoa digitou aqui vale
  /// mais que a base colaborativa. Empatadas, vale a mais nova ([newer]).
  /// Os alergênicos declarados das duas são somados.
  Product _combine(Product older, Product newer) {
    final base = switch ((_hasIngredients(older), _hasIngredients(newer))) {
      (true, true) => older.source.trust > newer.source.trust ? older : newer,
      (true, false) => older,
      _ => newer,
    };
    return Product(
      barcode: base.barcode,
      name: base.name,
      brand: base.brand,
      ingredientsText: base.ingredientsText,
      allergenTags: {...older.allergenTags, ...newer.allergenTags}.toList(),
      traceTags: {...older.traceTags, ...newer.traceTags}.toList(),
      source: base.source,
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
