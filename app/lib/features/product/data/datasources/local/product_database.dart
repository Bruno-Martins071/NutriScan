import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

abstract final class ProductDatabase {
  static const String fileName = 'nutriscan_products.db';
  static const int version = 4;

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
        source TEXT NOT NULL DEFAULT 'community',
        updated_at TEXT NOT NULL
      )
    ''');
    await _createMetadata(db);
  }

  /// Guarda, por exemplo, qual versão da base embutida já foi carregada.
  static Future<void> _createMetadata(Database db) async {
    await db.execute('''
      CREATE TABLE app_metadata (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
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
    if (oldVersion < 3) await _createMetadata(db);
    if (oldVersion < 4) {
      // Sem saber de onde veio o cache antigo, ele conta como base
      // colaborativa (nunca verde) até ser revalidado no Open Food Facts.
      await db.execute(
        "ALTER TABLE products ADD COLUMN source TEXT NOT NULL DEFAULT 'community'",
      );
      await db.update('products', {
        'source': 'typed_by_user',
      }, where: 'pending_share = 1');
      await db.update('products', {
        'updated_at': DateTime.fromMillisecondsSinceEpoch(
          0,
          isUtc: true,
        ).toIso8601String(),
      }, where: 'pending_share = 0');
    }
  }
}
