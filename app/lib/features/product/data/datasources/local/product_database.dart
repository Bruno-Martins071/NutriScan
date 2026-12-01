import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

abstract final class ProductDatabase {
  static const String fileName = 'nutriscan_products.db';
  static const int version = 2;

  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    final selectedFactory = factory ?? databaseFactory;
    final databasePath =
        path ?? p.join(await selectedFactory.getDatabasesPath(), fileName);

    return selectedFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: version,
        onCreate: _createSchema,
        onUpgrade: _upgradeSchema,
      ),
    );
  }

  static Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        barcode TEXT PRIMARY KEY,
        name TEXT NOT NULL DEFAULT '',
        brand TEXT NOT NULL DEFAULT '',
        ingredients_text TEXT NOT NULL DEFAULT '',
        allergen_tags TEXT NOT NULL DEFAULT '',
        trace_tags TEXT NOT NULL DEFAULT '',
        pending_share INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE products ADD COLUMN pending_share INTEGER NOT NULL DEFAULT 0',
      );
    }
  }
}
