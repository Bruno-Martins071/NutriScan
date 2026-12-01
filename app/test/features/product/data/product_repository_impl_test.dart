import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutriscan/features/product/data/datasources/local/product_database.dart';
import 'package:nutriscan/features/product/data/datasources/local/product_local_datasource.dart';
import 'package:nutriscan/features/product/data/datasources/remote/open_food_facts_datasource.dart';
import 'package:nutriscan/features/product/data/repositories/product_repository_impl.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../account/fakes/fake_account_repository.dart';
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

    test('completa o produto da API que veio sem ingredientes', () async {
      shared.stored[_barcode] = typed;

      final product = await repository(() async => _found(lang: 'fr'))
          .findByBarcode(_barcode);

      expect(product!.ingredientsText, typed.ingredientsText);
    });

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

    test('contribuição salva no aparelho e compartilha com o autor', () async {
      await repository(notFound).contribute(typed);
      final cached = await repository(
        notFound,
        online: false,
      ).findByBarcode(_barcode);

      expect(cached!.ingredientsText, typed.ingredientsText);
      expect(shared.stored[_barcode]!.ingredientsText, typed.ingredientsText);
      expect(shared.contributors[_barcode], 'user-1');
      expect(requests, 0);
    });

    test('contribuição fica só no aparelho sem conta ou com falha', () async {
      account.userId = null;
      await repository(notFound).contribute(typed);
      expect(shared.stored, isEmpty);

      account.userId = 'user-1';
      shared.fail = true;
      await repository(notFound).contribute(typed);
      final cached = await repository(
        notFound,
        online: false,
      ).findByBarcode(_barcode);

      expect(cached!.ingredientsText, typed.ingredientsText);
    });
  });
}
