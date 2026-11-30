import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutriscan/features/product/data/datasources/local/product_database.dart';
import 'package:nutriscan/features/product/data/datasources/local/product_local_datasource.dart';
import 'package:nutriscan/features/product/data/datasources/remote/open_food_facts_datasource.dart';
import 'package:nutriscan/features/product/data/repositories/product_repository_impl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    database = await ProductDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    requests = 0;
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
}
