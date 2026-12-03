import 'dart:developer' as developer;

import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/product.dart';
import '../../models/product_model.dart';
import 'product_database.dart';
import 'product_seed_datasource.dart';

class ProductLocalDataSource {
  ProductLocalDataSource({
    Future<Database> Function()? openDatabase,
    this._seed,
  }) : _openDatabase = openDatabase ?? ProductDatabase.open;

  static const String _seedVersionKey = 'seed_version';

  final Future<Database> Function() _openDatabase;
  final ProductSeedDataSource? _seed;
  Future<Database>? _database;

  Future<Database> get _db => _database ??= _openOrReset();

  Future<Database> _openOrReset() async {
    try {
      final db = await _openDatabase();
      await _loadSeed(db);
      return db;
    } catch (_) {
      _database = null;
      rethrow;
    }
  }

  /// Carrega a base embutida na primeira abertura e a cada nova versão dela.
  /// Nunca substitui o que já está no aparelho: cache mais novo ou
  /// ingredientes digitados pelo usuário valem mais que a base embutida.
  Future<void> _loadSeed(Database db) async {
    final source = _seed;
    if (source == null) return;

    try {
      final seed = await source.load();
      final loaded = await db.query(
        'app_metadata',
        where: 'key = ?',
        whereArgs: [_seedVersionKey],
        limit: 1,
      );
      if (loaded.firstOrNull?['value'] == seed.version) return;

      // Data antiga: com internet, o app ainda revalida o produto online.
      final updatedAt = DateTime.fromMillisecondsSinceEpoch(
        0,
        isUtc: true,
      ).toIso8601String();
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (final product in seed.products) {
          batch.insert('products', {
            ...ProductModel.toMap(product),
            'pending_share': 0,
            'updated_at': updatedAt,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
        batch.insert('app_metadata', {
          'key': _seedVersionKey,
          'value': seed.version,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        await batch.commit(noResult: true);
      });
    } catch (error, stackTrace) {
      // Sem a base embutida o app segue com o cache e a consulta online.
      developer.log(
        'Falha ao carregar a base de produtos embutida',
        name: 'ProductLocalDataSource',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<Product?> findByBarcode(String barcode) async =>
      (await findCachedByBarcode(barcode))?.product;

  Future<({Product product, DateTime? updatedAt, bool pendingShare})?>
  findCachedByBarcode(String barcode) async {
    final db = await _db;
    final rows = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    developer.log(
      'findByBarcode($barcode): ${rows.firstOrNull ?? 'sem cache'}',
      name: 'ProductLocalDataSource',
    );
    if (rows.isEmpty) return null;
    return (
      product: ProductModel.fromMap(rows.first),
      pendingShare: rows.first['pending_share'] == 1,
      updatedAt: DateTime.tryParse(rows.first['updated_at'] as String),
    );
  }

  Future<void> save(
    Product product, {
    DateTime? updatedAt,
    bool pendingShare = false,
  }) async {
    final db = await _db;
    await db.insert('products', {
      ...ProductModel.toMap(product),
      'pending_share': pendingShare ? 1 : 0,
      'updated_at': (updatedAt ?? DateTime.now()).toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Product>> findPendingShare() async {
    final db = await _db;
    final rows = await db.query('products', where: 'pending_share = 1');
    return rows.map(ProductModel.fromMap).toList();
  }

  Future<void> markShared(Product product) async {
    final db = await _db;
    await db.update(
      'products',
      {'pending_share': 0},
      where: 'barcode = ? AND ingredients_text = ?',
      whereArgs: [product.barcode, product.ingredientsText],
    );
  }
}
