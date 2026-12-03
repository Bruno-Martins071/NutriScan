import 'dart:developer' as developer;

import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/product.dart';
import '../../models/product_model.dart';
import 'product_database.dart';

class ProductLocalDataSource {
  ProductLocalDataSource({Future<Database> Function()? openDatabase})
    : _openDatabase = openDatabase ?? ProductDatabase.open;

  final Future<Database> Function() _openDatabase;
  Future<Database>? _database;

  Future<Database> get _db => _database ??= _openOrReset();

  Future<Database> _openOrReset() async {
    try {
      return await _openDatabase();
    } catch (_) {
      _database = null;
      rethrow;
    }
  }

  Future<({Product product, DateTime? updatedAt})?> findByBarcode(
    String barcode,
  ) async {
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
      updatedAt: DateTime.tryParse(rows.first['updated_at'] as String),
    );
  }

  Future<void> save(Product product, {DateTime? updatedAt}) async {
    final db = await _db;
    await db.insert('products', {
      ...ProductModel.toMap(product),
      'updated_at': (updatedAt ?? DateTime.now()).toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
