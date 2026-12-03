import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/data/repositories/allergen_repository_impl.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_product_allergens.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/contribute_product_ingredients.dart';
import 'package:nutriscan/features/history/domain/entities/history_entry.dart';
import 'package:nutriscan/features/history/domain/usecases/record_scan.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/product/domain/repositories/product_repository.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';

import '../../history/presentation/fake_history_repository.dart';
import '../../profile/fakes/fake_profile_repository.dart';

class _InMemoryProductRepository implements ProductRepository {
  _InMemoryProductRepository(List<Product> products)
    : stored = {for (final product in products) product.barcode: product};

  final Map<String, Product> stored;
  final List<Product> contributions = [];
  Object? findError;
  Object? contributeError;

  @override
  Future<Product?> findByBarcode(String barcode) async {
    if (findError != null) throw findError!;
    return stored[barcode];
  }

  @override
  Future<void> contribute(Product product) async {
    if (contributeError != null) throw contributeError!;
    contributions.add(product);
    stored[product.barcode] = product;
  }

  @override
  Future<void> syncContributions() async {}
}

class _BrokenHistoryRepository extends FakeHistoryRepository {
  _BrokenHistoryRepository() : super(entries: []);

  @override
  Future<HistoryEntry> addEntry(HistoryEntry entry) =>
      Future.error(StateError('banco de histórico travado'));
}

const _chocolateCode = '7891000100103';
const _granolaCode = '7896000000001';
const _unknownCode = '0000000000000';

const _chocolate = Product(
  barcode: _chocolateCode,
  name: 'Chocolate ao Leite',
  brand: 'Lacta',
  ingredientsText: 'Açúcar, leite em pó, manteiga de cacau, aromatizante.',
);
const _granolaWithoutIngredients = Product(
  barcode: _granolaCode,
  name: 'Granola',
  brand: 'Mãe Terra',
);

final _lactoseProfile = UserProfile(
  id: 1,
  name: 'Ana',
  allergies: [fakeDefaultAllergies[1]],
);
final _glutenProfile = UserProfile(
  id: 1,
  name: 'Ana',
  allergies: [fakeDefaultAllergies[0]],
);

void main() {
  late _InMemoryProductRepository products;
  late FakeProfileRepository profiles;
  late FakeHistoryRepository history;

  setUp(() {
    products = _InMemoryProductRepository([
      _chocolate,
      _granolaWithoutIngredients,
    ]);
    profiles = FakeProfileRepository(profile: _lactoseProfile);
    history = FakeHistoryRepository(entries: []);
  });

  CheckBarcodeAllergens checkBarcode() => CheckBarcodeAllergens(
    products,
    CheckProductAllergens(profiles, AllergenRepositoryImpl()),
    RecordScan(history, clock: () => testNow),
  );

  ContributeProductIngredients contribute() =>
      ContributeProductIngredients(products, checkBarcode());

  group('CheckBarcodeAllergens', () {
    test('produto com alergênico fica vermelho e entra no histórico', () async {
      final check = await checkBarcode()(_chocolateCode);

      expect(check.product, same(_chocolate));
      expect(check.result.status, AllergenCheckStatus.containsAllergen);
      expect(check.result.alerts.single.allergy, fakeDefaultAllergies[1]);
      expect(check.result.alerts.single.matchedTerms, contains('Leite'));

      final entry = history.stored.single;
      expect(entry.productName, 'Chocolate ao Leite');
      expect(entry.brand, 'Lacta');
      expect(entry.barcode, _chocolateCode);
      expect(entry.verdict, HistoryVerdict.containsAllergen);
      expect(entry.scannedAt, testNow);
    });

    test('lista com itens fora do vocabulario exige atencao', () async {
      profiles.profile = _glutenProfile;

      final check = await checkBarcode()(_chocolateCode);

      expect(check.result.status, AllergenCheckStatus.insufficientData);
      expect(check.result.alerts, isEmpty);
      expect(history.stored.single.verdict, HistoryVerdict.attention);
    });

    test(
      'código desconhecido vira falta de dados e não grava histórico',
      () async {
        final check = await checkBarcode()(_unknownCode);

        expect(check.product, isNull);
        expect(check.result.status, AllergenCheckStatus.insufficientData);
        expect(history.stored, isEmpty);
      },
    );

    test('produto sem ingredientes nunca fica verde', () async {
      final check = await checkBarcode()(_granolaCode);

      expect(check.product, same(_granolaWithoutIngredients));
      expect(check.result.status, AllergenCheckStatus.insufficientData);
      expect(history.stored.single.verdict, HistoryVerdict.attention);
    });

    test('perfil sem alergias não registra a leitura', () async {
      profiles.profile = const UserProfile(id: 1, name: 'Ana');

      final check = await checkBarcode()(_chocolateCode);

      expect(check.result.status, AllergenCheckStatus.noRestrictions);
      expect(history.stored, isEmpty);
    });

    test('falha no histórico não impede o resultado', () async {
      history = _BrokenHistoryRepository();

      final check = await checkBarcode()(_chocolateCode);

      expect(check.result.status, AllergenCheckStatus.containsAllergen);
    });

    test('falha ao buscar o produto chega à tela como erro', () async {
      products.findError = StateError('sem rede');

      await expectLater(checkBarcode()(_chocolateCode), throwsStateError);
      expect(history.stored, isEmpty);
    });

    test('reabrir pelo histórico analisa sem gravar nova leitura', () async {
      final check = await checkBarcode()(_chocolateCode, record: false);

      expect(check.result.status, AllergenCheckStatus.containsAllergen);
      expect(history.stored, isEmpty);
    });
  });

  group('ContributeProductIngredients', () {
    test('sem código só analisa: não salva nem compartilha', () async {
      final check = await contribute()(
        barcode: '  ',
        name: '',
        brand: '',
        ingredientsText: ' Aveia, mel, iogurte desidratado. ',
      );

      expect(products.contributions, isEmpty);
      expect(
        check.product?.ingredientsText,
        'Aveia, mel, iogurte desidratado.',
      );
      expect(check.result.status, AllergenCheckStatus.containsAllergen);

      final entry = history.stored.single;
      expect(entry.productName, 'Produto digitado');
      expect(entry.barcode, isNull);
      expect(entry.verdict, HistoryVerdict.containsAllergen);
    });

    test('salva o produto limpo e reanalisa pelo código', () async {
      final check = await contribute()(
        barcode: _unknownCode,
        name: '  Biscoito de Arroz ',
        brand: ' Camil ',
        ingredientsText: '  Farinha de arroz, sal.  ',
      );

      final saved = products.contributions.single;
      expect(saved.barcode, _unknownCode);
      expect(saved.name, 'Biscoito de Arroz');
      expect(saved.brand, 'Camil');
      expect(saved.ingredientsText, 'Farinha de arroz, sal.');

      expect(check.product?.name, 'Biscoito de Arroz');
      expect(check.result.status, AllergenCheckStatus.safe);
      expect(history.stored.single.productName, 'Biscoito de Arroz');
    });

    test('ingredientes digitados com alergênico ficam vermelhos', () async {
      final check = await contribute()(
        barcode: _granolaCode,
        name: 'Granola',
        brand: 'Mãe Terra',
        ingredientsText: 'Aveia, mel, iogurte desidratado.',
      );

      expect(check.result.status, AllergenCheckStatus.containsAllergen);
      expect(check.result.alerts.single.matchedTerms, ['Iogurte']);
      expect(history.stored.single.verdict, HistoryVerdict.containsAllergen);
    });

    test('contribuição sem nome registra pelo código', () async {
      await contribute()(
        barcode: _unknownCode,
        name: '   ',
        brand: '',
        ingredientsText: 'Farinha de arroz.',
      );

      expect(history.stored.single.productName, 'Código $_unknownCode');
    });

    test('falha ao salvar propaga e não reanalisa', () async {
      products.contributeError = StateError('base indisponível');

      await expectLater(
        contribute()(
          barcode: _unknownCode,
          name: 'Biscoito',
          brand: '',
          ingredientsText: 'Farinha de arroz.',
        ),
        throwsStateError,
      );
      expect(products.stored.containsKey(_unknownCode), isFalse);
      expect(history.stored, isEmpty);
    });
  });
}
