import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutriscan/features/allergen_check/data/repositories/allergen_repository_impl.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_product_allergens.dart';
import 'package:nutriscan/features/product/data/datasources/local/product_database.dart';
import 'package:nutriscan/features/product/data/datasources/local/product_local_datasource.dart';
import 'package:nutriscan/features/product/data/datasources/local/product_seed_datasource.dart';
import 'package:nutriscan/features/product/data/datasources/remote/open_food_facts_datasource.dart';
import 'package:nutriscan/features/product/data/repositories/product_repository_impl.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../account/fakes/fake_account_repository.dart';
import '../../profile/fakes/fake_profile_repository.dart';
import '../fakes/fake_shared_product_datasource.dart';

const _milkCode = '7891000100103';
const _tapiocaCode = '7898994081623';

Map<String, Object?> _milk({String ingredients = 'Leite integral e açúcar.'}) =>
    {
      'barcode': _milkCode,
      'name': 'Leite Condensado',
      'brand': 'Moça',
      'ingredientsText': ingredients,
      'allergenTags': ['en:milk'],
      'traceTags': <String>[],
    };

const Map<String, Object?> _tapioca = {
  'barcode': _tapiocaCode,
  'name': 'Goma pronta pra tapioca',
  'brand': 'Da Terrinha',
  'ingredientsText': 'Polvilho, água e sal.',
  'allergenTags': <String>[],
  'traceTags': <String>[],
};

String _seedJson(String version, List<Map<String, Object?>> products) =>
    jsonEncode({'version': version, 'products': products});

ProductSeedDataSource _seed(String version, List<Map<String, Object?>> items) =>
    ProductSeedDataSource(loadJson: () async => _seedJson(version, items));

void main() {
  late Database database;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    database = await ProductDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() => database.close());

  ProductLocalDataSource local(ProductSeedDataSource? seed) =>
      ProductLocalDataSource(openDatabase: () async => database, seed: seed);

  ProductRepositoryImpl offlineRepository(ProductLocalDataSource local) =>
      ProductRepositoryImpl(
        local,
        OpenFoodFactsDataSource(
          client: MockClient((_) async => http.Response('', 500)),
        ),
        FakeSharedProductDataSource(),
        FakeAccountRepository(),
        isOnline: () async => false,
      );

  group('ProductSeedDataSource', () {
    test('lê os produtos e ignora os sem código ou sem ingredientes', () async {
      final seed = await _seed('v1', [
        _milk(),
        {..._tapioca, 'ingredientsText': '  '},
        {..._tapioca, 'barcode': ''},
      ]).load();

      expect(seed.version, 'v1');
      expect(seed.products.single.barcode, _milkCode);
      expect(seed.products.single.allergenTags, ['en:milk']);
    });

    test('a base embutida no app é válida', () async {
      final seed = await ProductSeedDataSource(
        loadJson: () => File(ProductSeedDataSource.assetPath).readAsString(),
      ).load();
      final raw =
          jsonDecode(
                File(ProductSeedDataSource.assetPath).readAsStringSync(),
              )['products']
              as List;
      final barcodes = seed.products.map((p) => p.barcode).toSet();

      expect(seed.products, isNotEmpty);
      expect(seed.products, hasLength(raw.length));
      expect(barcodes, hasLength(seed.products.length));
      expect(barcodes.every(RegExp(r'^\d{8,14}$').hasMatch), isTrue);
    });
  });

  group('carga da base embutida', () {
    test('produto da base é encontrado sem internet na 1ª leitura', () async {
      final repository = offlineRepository(local(_seed('v1', [_milk()])));

      final product = await repository.findByBarcode(_milkCode);

      expect(product!.name, 'Leite Condensado');
      expect(product.source, ProductSource.official);
      expect(product.ingredientsText, 'Leite integral e açúcar.');
      expect(product.allergenTags, ['en:milk']);
    });

    test('a análise offline usa os dados da base embutida', () async {
      final repository = offlineRepository(
        local(_seed('v1', [_milk(), _tapioca])),
      );
      final analyze = CheckProductAllergens(
        FakeProfileRepository(
          profile: UserProfile(id: 1, allergies: [fakeDefaultAllergies[1]]),
        ),
        AllergenRepositoryImpl(),
      );

      final milk = await analyze(await repository.findByBarcode(_milkCode));
      final tapioca = await analyze(
        await repository.findByBarcode(_tapiocaCode),
      );

      expect(milk.status, AllergenCheckStatus.containsAllergen);
      expect(tapioca.status, AllergenCheckStatus.safe);
    });

    test('não sobrescreve o que já está no aparelho', () async {
      await local(null).save(
        const Product(
          barcode: _milkCode,
          name: 'Digitado pelo usuário',
          ingredientsText: 'Leite, açúcar, lactose.',
        ),
        pendingShare: true,
      );

      final cached = await local(
        _seed('v1', [_milk(ingredients: 'Versão da base.')]),
      ).findCachedByBarcode(_milkCode);

      expect(cached!.product.name, 'Digitado pelo usuário');
      expect(cached.pendingShare, isTrue);
    });

    test('carrega uma vez por versão da base', () async {
      await local(_seed('v1', [_milk()])).findByBarcode(_milkCode);
      await database.delete('products');

      final sameVersion = await local(_seed('v1', [_milk()]))
          .findByBarcode(_milkCode);
      final newVersion = await local(_seed('v2', [_milk()]))
          .findByBarcode(_milkCode);

      expect(sameVersion, isNull);
      expect(newVersion, isNotNull);
    });

    test('produto da base não é enviado para a base colaborativa', () async {
      final source = local(_seed('v1', [_milk()]));

      expect(await source.findPendingShare(), isEmpty);
    });

    test('falha ao ler a base não impede o uso do banco', () async {
      final source = local(
        ProductSeedDataSource(loadJson: () async => throw StateError('x')),
      );

      await source.save(const Product(barcode: _milkCode, name: 'Cache'));

      expect((await source.findByBarcode(_milkCode))!.name, 'Cache');
    });
  });
}
