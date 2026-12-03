import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutriscan/features/allergen_check/data/repositories/allergen_repository_impl.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_product_allergens.dart';
import 'package:nutriscan/features/product/data/datasources/local/product_database.dart';
import 'package:nutriscan/features/product/data/datasources/local/product_local_datasource.dart';
import 'package:nutriscan/features/product/data/datasources/remote/open_food_facts_datasource.dart';
import 'package:nutriscan/features/product/data/repositories/product_repository_impl.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../account/fakes/fake_account_repository.dart';
import '../../profile/fakes/fake_profile_repository.dart';
import '../fakes/fake_shared_product_datasource.dart';

const _barcode = '7891000100103';

http.Response _found({String lang = 'pt', String? ingredientsPt}) {
  return http.Response.bytes(
    utf8.encode(
      jsonEncode({
        'code': _barcode,
        'status': 1,
        'product': {
          'product_name': 'Leite Condensado',
          'brands': 'Moça',
          'lang': lang,
          'ingredients_text': 'LEITE INTEGRAL, AÇÚCAR E LACTOSE.',
          'ingredients_text_pt': ?ingredientsPt,
          'allergens_tags': ['en:milk'],
          'traces_tags': <String>[],
        },
      }),
    ),
    200,
  );
}

void main() {
  late Database database;
  late int requests;
  late FakeSharedProductDataSource shared;
  late FakeAccountRepository account;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    database = await ProductDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    requests = 0;
    shared = FakeSharedProductDataSource();
    account = FakeAccountRepository();
  });

  tearDown(() => database.close());

  ProductRepositoryImpl repository(
    Future<http.Response> Function() respond, {
    bool online = true,
  }) {
    return ProductRepositoryImpl(
      ProductLocalDataSource(openDatabase: () async => database),
      OpenFoodFactsDataSource(
        client: MockClient((request) {
          requests++;
          return respond();
        }),
      ),
      shared,
      account,
      isOnline: () async => online,
    );
  }

  test('busca no Open Food Facts e reutiliza o cache offline', () async {
    final product = await repository(() async => _found())
        .findByBarcode(_barcode);
    final cached = await repository(
      () async => _found(),
      online: false,
    ).findByBarcode(_barcode);

    expect(product!.name, 'Leite Condensado');
    expect(product.ingredientsText, 'LEITE INTEGRAL, AÇÚCAR E LACTOSE.');
    expect(product.allergenTags, ['en:milk']);
    expect(cached!.ingredientsText, product.ingredientsText);
    expect(cached.allergenTags, ['en:milk']);
    expect(cached.traceTags, isEmpty);
    expect(requests, 1);
  });

  group('cache primeiro (RNF07)', () {
    const old = Product(
      barcode: _barcode,
      name: 'Leite Condensado antigo',
      ingredientsText: 'Leite integral e açúcar.',
      allergenTags: ['en:milk'],
    );

    Future<void> saveOld({required DateTime updatedAt}) =>
        ProductLocalDataSource(openDatabase: () async => database)
            .save(old, updatedAt: updatedAt);

    test('cache recente responde sem consultar a API', () async {
      await saveOld(updatedAt: DateTime.now());
      final source = repository(() async => _found());

      final product = await source.findByBarcode(_barcode);
      await source.pendingRefreshes;

      expect(product!.name, 'Leite Condensado antigo');
      expect(requests, 0);
    });

    test(
      'cache vencido aparece na hora e se atualiza em segundo plano',
      () async {
        await saveOld(updatedAt: DateTime(2000));
        final source = repository(() async => _found());

        final product = await source.findByBarcode(_barcode);
        expect(product!.name, 'Leite Condensado antigo');

        await source.pendingRefreshes;
        expect(requests, 1);
        final refreshed = await repository(
          () async => _found(),
          online: false,
        ).findByBarcode(_barcode);
        expect(refreshed!.name, 'Leite Condensado');
      },
    );

    test('cache vencido sem internet não tenta atualizar', () async {
      await saveOld(updatedAt: DateTime(2000));
      final source = repository(() async => _found(), online: false);

      final product = await source.findByBarcode(_barcode);
      await source.pendingRefreshes;

      expect(product!.name, 'Leite Condensado antigo');
      expect(requests, 0);
    });

    test('falha na atualização mantém o cache', () async {
      await saveOld(updatedAt: DateTime(2000));
      final source = repository(
        () async => throw http.ClientException('sem rede'),
      );

      await source.findByBarcode(_barcode);
      await source.pendingRefreshes;
      final cached = await source.findByBarcode(_barcode);

      expect(cached!.name, 'Leite Condensado antigo');
    });
  });

  test('descarta ingredientes que não estão em português', () async {
    final product = await repository(() async => _found(lang: 'fr'))
        .findByBarcode(_barcode);

    expect(product!.ingredientsText, '');
  });

  test('não consulta a API sem conexão', () async {
    final product = await repository(
      () async => _found(),
      online: false,
    ).findByBarcode(_barcode);

    expect(product, isNull);
    expect(requests, 0);
  });

  test('retorna nulo quando o produto não existe ou a rede falha', () async {
    final notFound = await repository(
      () async => http.Response('{"code":"$_barcode","status":0}', 200),
    ).findByBarcode(_barcode);
    final failed = await repository(
      () async => throw http.ClientException('sem rede'),
    ).findByBarcode(_barcode);

    expect(notFound, isNull);
    expect(failed, isNull);
  });

  test('usa o nome em outro campo quando product_name vem vazio', () async {
    final product = await repository(
      () async => http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'code': _barcode,
            'status': 1,
            'product': {
              'product_name': '',
              'product_name_pt': 'Chocolate Bar',
              'product_name_en': 'Crunch',
              'brands': 'Nestlé',
              'lang': 'fr',
            },
          }),
        ),
        200,
      ),
    ).findByBarcode(_barcode);

    expect(product!.name, 'Chocolate Bar');
  });

  group('base colaborativa', () {
    const typed = Product(
      barcode: _barcode,
      name: 'Leite Condensado',
      ingredientsText: 'Leite integral, açúcar e lactose.',
    );

    Future<http.Response> notFound() async =>
        http.Response('{"code":"$_barcode","status":0}', 200);

    test(
      'usa o produto compartilhado quando a API não tem o produto',
      () async {
        shared.stored[_barcode] = typed;

        final product = await repository(notFound).findByBarcode(_barcode);
        final cached = await repository(
          notFound,
          online: false,
        ).findByBarcode(_barcode);

        expect(product!.ingredientsText, typed.ingredientsText);
        expect(cached!.ingredientsText, typed.ingredientsText);
      },
    );

    test(
      'fallback preserva as tags das duas fontes inclusive no cache',
      () async {
        shared.stored[_barcode] = const Product(
          barcode: _barcode,
          ingredientsText: 'Arroz',
          traceTags: ['en:soybeans'],
        );

        final product = await repository(() async => _found(lang: 'fr'))
            .findByBarcode(_barcode);

        final cached = await repository(
          notFound,
          online: false,
        ).findByBarcode(_barcode);
        final check = CheckProductAllergens(
          FakeProfileRepository(
            profile: UserProfile(
              allergies: [
                fakeDefaultAllergies.firstWhere(
                  (a) => a.code == 'milk_protein',
                ),
              ],
            ),
          ),
          AllergenRepositoryImpl(),
        );
        for (final entry in [product!, cached!]) {
          expect(entry.ingredientsText, 'Arroz');
          expect(entry.allergenTags, ['en:milk']);
          expect(entry.traceTags, ['en:soybeans']);
          expect(
            (await check(entry)).status,
            AllergenCheckStatus.containsAllergen,
          );
        }
      },
    );

    test(
      'mantém o resultado da API quando a base colaborativa falha',
      () async {
        shared.fail = true;

        final product = await repository(() async => _found(lang: 'fr'))
            .findByBarcode(_barcode);

        expect(product!.name, 'Leite Condensado');
        expect(product.ingredientsText, '');
      },
    );

    test(
      'revalidação preserva tags até receber dados completos do OFF',
      () async {
        final first = await repository(() async => _found(lang: 'fr'))
            .findByBarcode(_barcode);
        expect(first!.allergenTags, ['en:milk']);
        shared.stored[_barcode] = const Product(
          barcode: _barcode,
          ingredientsText: 'Arroz',
        );
        final retry = await repository(() async => http.Response('', 503))
            .findByBarcode(_barcode);
        expect(retry!.allergenTags, ['en:milk']);
        final offline = repository(notFound, online: false);
        expect((await offline.findByBarcode(_barcode))!.allergenTags, [
          'en:milk',
        ]);

        await database.update('products', {
          'updated_at': '2000-01-01T00:00:00Z',
        });
        final partialSource = repository(
          () async => http.Response(
            '{"status":1,"product":{"lang":"pt","ingredients_text":"Arroz"}}',
            200,
          ),
        );
        final partial = await partialSource.findByBarcode(_barcode);
        await partialSource.pendingRefreshes;
        expect(partial!.allergenTags, ['en:milk']);
        expect((await offline.findByBarcode(_barcode))!.allergenTags, [
          'en:milk',
        ]);

        final updatedSource = repository(
          () async => http.Response(
            '{"status":1,"product":{"lang":"pt","ingredients_text":"Arroz","allergens_tags":[],"traces_tags":[]}}',
            200,
          ),
        );
        // O cache vencido aparece na hora; os dados completos ficam para a
        // próxima leitura.
        final stale = await updatedSource.findByBarcode(_barcode);
        expect(stale!.allergenTags, ['en:milk']);
        await updatedSource.pendingRefreshes;
        expect((await offline.findByBarcode(_barcode))!.allergenTags, isEmpty);
      },
    );

    test('contribuição salva no aparelho e compartilha com o autor', () async {
      final contributing = repository(notFound);
      await contributing.contribute(typed);
      await contributing.syncContributions();
      final cached = await repository(
        notFound,
        online: false,
      ).findByBarcode(_barcode);

      expect(cached!.ingredientsText, typed.ingredientsText);
      expect(shared.stored[_barcode]!.ingredientsText, typed.ingredientsText);
      expect(shared.contributors[_barcode], 'user-1');
      expect(requests, 0);
    });

    test(
      'contribuição sem conta fica no aparelho e é enviada depois',
      () async {
        account.userId = null;
        final contributing = repository(notFound);
        await contributing.contribute(typed);
        await contributing.syncContributions();
        await database.update('products', {
          'updated_at': '2000-01-01T00:00:00Z',
        });
        final cached = await repository(
          () async => _found(ingredientsPt: 'Arroz'),
        ).findByBarcode(_barcode);

        expect(shared.stored, isEmpty);
        expect(cached!.ingredientsText, typed.ingredientsText);
        expect(requests, 0);

        account.userId = 'user-1';
        await contributing.syncContributions();

        expect(shared.stored[_barcode]!.ingredientsText, typed.ingredientsText);
      },
    );

    test('produto da base colaborativa nunca fica verde', () async {
      shared.stored[_barcode] = const Product(
        barcode: _barcode,
        name: 'Biscoito de arroz',
        ingredientsText: 'Farinha de arroz, sal.',
      );

      final product = await repository(notFound).findByBarcode(_barcode);
      final cached = await repository(
        notFound,
        online: false,
      ).findByBarcode(_barcode);
      final check = CheckProductAllergens(
        FakeProfileRepository(
          profile: UserProfile(allergies: [fakeDefaultAllergies[1]]),
        ),
        AllergenRepositoryImpl(),
      );

      expect(product!.source, ProductSource.community);
      expect(cached!.source, ProductSource.community);
      expect((await check(cached)).status, AllergenCheckStatus.unverified);
    });

    test('registro de outra pessoa não é alterado; a lista digitada aqui '
        'continua valendo neste aparelho', () async {
      shared.stored[_barcode] = const Product(
        barcode: _barcode,
        ingredientsText: 'Arroz, sal.',
      );
      shared.contributors[_barcode] = 'outra-pessoa';

      final contributing = repository(notFound);
      await contributing.contribute(typed);
      await contributing.syncContributions();

      expect(shared.stored[_barcode]!.ingredientsText, 'Arroz, sal.');
      expect(shared.contributors[_barcode], 'outra-pessoa');
      expect(
        await ProductLocalDataSource(openDatabase: () async => database)
            .findPendingShare(),
        isEmpty,
      );

      // Revalidar não troca a lista digitada aqui pela da outra pessoa.
      await database.update('products', {'updated_at': '2000-01-01T00:00:00Z'});
      final refreshing = repository(notFound);
      await refreshing.findByBarcode(_barcode);
      await refreshing.pendingRefreshes;
      final cached = await repository(
        notFound,
        online: false,
      ).findByBarcode(_barcode);

      expect(cached!.ingredientsText, typed.ingredientsText);
      expect(cached.source, ProductSource.typedByUser);
    });

    test('lista oficial vale mais que a da base colaborativa', () async {
      await ProductLocalDataSource(openDatabase: () async => database).save(
        const Product(
          barcode: _barcode,
          ingredientsText: 'Leite integral, açúcar.',
        ),
        updatedAt: DateTime(2000),
      );
      shared.stored[_barcode] = const Product(
        barcode: _barcode,
        ingredientsText: 'Açúcar.',
      );

      final refreshing = repository(() async => _found(lang: 'fr'));
      await refreshing.findByBarcode(_barcode);
      await refreshing.pendingRefreshes;
      final cached = await repository(
        notFound,
        online: false,
      ).findByBarcode(_barcode);

      expect(cached!.ingredientsText, 'Leite integral, açúcar.');
      expect(cached.source, ProductSource.official);
    });

    test('reenvia a contribuição que falhou e não repete a enviada', () async {
      shared.fail = true;
      final contributing = repository(notFound);
      await contributing.contribute(typed);
      await contributing.syncContributions();
      expect(shared.stored, isEmpty);

      shared.fail = false;
      await contributing.syncContributions();
      shared.stored.clear();
      await contributing.syncContributions();

      expect(shared.stored, isEmpty);
      expect(shared.contributors[_barcode], 'user-1');
    });
  });

  test('atualiza o banco da versão 1 mantendo o cache', () async {
    final path =
        '${await databaseFactoryFfi.getDatabasesPath()}/products_upgrade_test.db';
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

    final legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE products (
              barcode TEXT PRIMARY KEY,
              name TEXT NOT NULL DEFAULT '',
              brand TEXT NOT NULL DEFAULT '',
              ingredients_text TEXT NOT NULL DEFAULT '',
              allergen_tags TEXT NOT NULL DEFAULT '',
              trace_tags TEXT NOT NULL DEFAULT '',
              updated_at TEXT NOT NULL
            )
          ''');
          await db.insert('products', {
            'barcode': _barcode,
            'name': 'Leite Condensado',
            'ingredients_text': 'Leite e açúcar.',
            'updated_at': '2026-11-23',
          });
        },
      ),
    );
    await legacy.close();

    final upgraded = await ProductDatabase.open(
      factory: databaseFactoryFfi,
      path: path,
    );
    addTearDown(upgraded.close);
    final dataSource = ProductLocalDataSource(
      openDatabase: () async => upgraded,
    );

    final migrated = await dataSource.findCachedByBarcode(_barcode);
    expect(migrated!.product.name, 'Leite Condensado');
    // Origem desconhecida: conta como base colaborativa e é revalidada.
    expect(migrated.product.source, ProductSource.community);
    expect(migrated.updatedAt, DateTime.utc(1970));
    expect(await dataSource.findPendingShare(), isEmpty);
  });
}
