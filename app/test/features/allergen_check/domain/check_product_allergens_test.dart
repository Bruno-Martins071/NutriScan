import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/data/repositories/allergen_repository_impl.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_product_allergens.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/profile/data/datasources/local/restriction_suggestions.dart';
import 'package:nutriscan/features/profile/domain/entities/allergy.dart';
import 'package:nutriscan/features/profile/domain/entities/restriction_suggestion.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';
import 'package:nutriscan/features/profile/domain/repositories/profile_repository.dart';

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository(this.profile);

  final UserProfile? profile;

  @override
  Future<List<Allergy>> getDefaultAllergies() async => const [];

  @override
  Future<List<RestrictionSuggestion>> getRestrictionSuggestions() async =>
      restrictionSuggestions;

  @override
  Future<UserProfile?> getProfile() async => profile;

  @override
  Future<UserProfile> saveProfile(UserProfile profile) async => profile;

  @override
  Future<void> syncAccount() async {}
}

const _milk = Allergy(code: 'milk_protein', name: 'Leite (proteína)');
const _soy = Allergy(code: 'soy', name: 'Soja');
const _egg = Allergy(code: 'egg', name: 'Ovo');
const _gluten = Allergy(code: 'gluten', name: 'Glúten');
const _nuts = Allergy(code: 'tree_nuts', name: 'Castanhas');
const _yellowDye = Allergy(name: 'Corante amarelo', isCustom: true);

Future<AllergenCheckResult> Function(String? ingredients) _engine(
  List<Allergy> allergies, {
  bool warnAboutTraces = true,
}) {
  final checkProduct = _useCase(allergies, warnAboutTraces: warnAboutTraces);
  return (ingredients) => checkProduct(
    ingredients == null
        ? null
        : Product(barcode: '1', ingredientsText: ingredients),
  );
}

CheckProductAllergens _useCase(
  List<Allergy> allergies, {
  bool warnAboutTraces = true,
}) {
  return CheckProductAllergens(
    _FakeProfileRepository(
      UserProfile(allergies: allergies, warnAboutTraces: warnAboutTraces),
    ),
    AllergenRepositoryImpl(),
  );
}

void main() {
  test('identifica alérgeno por outra nomenclatura', () async {
    final result = await _engine([_milk, _soy])(
      'Açúcar, CASEINATO de sódio, soro de leite e aromatizante.',
    );

    expect(result.status, AllergenCheckStatus.containsAllergen);
    expect(result.alerts, hasLength(1));
    expect(result.alerts.single.allergy, _milk);
    expect(result.alerts.single.matchedTerms, ['Leite', 'Caseinato']);
    expect(result.alerts.single.isTrace, isFalse);
  });

  test('identifica plural e ignora palavras que só contêm o termo', () async {
    final found = await _engine([_egg, _nuts])('Farinha, ovos e nozes.');
    final notFound = await _engine([_egg])('Polvilho novo, sal.');

    expect(found.alerts.map((alert) => alert.allergy), [_egg, _nuts]);
    expect(notFound.status, AllergenCheckStatus.safe);
  });

  test('usa os apelidos das sugestões para alergias personalizadas', () async {
    final result = await _engine([_yellowDye])(
      'Açúcar, corante tartrazina (INS 102).',
    );

    expect(result.status, AllergenCheckStatus.containsAllergen);
    expect(result.alerts.single.matchedTerms, ['Tartrazina', 'INS 102']);
  });

  test('classifica "pode conter" como traços', () async {
    final result = await _engine([_soy])(
      'Farinha de arroz, sal. Pode conter soja e amendoim.',
    );

    expect(result.status, AllergenCheckStatus.traces);
    expect(result.alerts.single.isTrace, isTrue);
  });

  test('traços continuam amarelos mesmo com aviso desativado', () async {
    final result = await _engine([_soy], warnAboutTraces: false)(
      'Farinha de arroz. Pode conter soja.',
    );

    expect(result.status, AllergenCheckStatus.traces);
    expect(result.alerts.single.isTrace, isTrue);
  });

  test('declaração positiva reabre o escopo após negação ou traços', () async {
    for (final text in [
      'Não contém glúten, contém soja',
      'Pode conter leite e contém soja',
      'Arroz. Não contém glúten nem lactose, mas há soja',
      'Não inclui trigo, porém possui soja',
    ]) {
      final result = await _engine([_soy])(text);
      expect(result.status, AllergenCheckStatus.containsAllergen, reason: text);
    }
  });

  test(
    'listas ausentes ou parciais exigem atenção, preservando alertas positivos',
    () async {
      final engine = _engine([_soy]);
      for (final text in [
        'não informado',
        'Ingredientes: sem informações',
        'Arroz, etc.',
        'Não contém leite',
        'aguardando cadastro',
        'Arroz, ingrediente desconhecido',
        'Arroz e xyz',
        'Arroz e outros ingredientes',
        'Arroz - demais ingredientes a confirmar',
      ]) {
        expect(
          (await engine(text)).status,
          AllergenCheckStatus.insufficientData,
          reason: text,
        );
      }
      expect(
        (await engine('Soja, etc.')).status,
        AllergenCheckStatus.containsAllergen,
      );
    },
  );

  test('ignora declarações de ausência', () async {
    final engine = _engine([_gluten, _milk]);
    final original = await engine(
      'Arroz, sal, bebida sem leite. NÃO CONTÉM GLÚTEN.',
    );
    expect(original.alerts, isEmpty);
    expect(original.status, AllergenCheckStatus.insufficientData);
    final known = await engine('Arroz, sal. NÃO CONTÉM GLÚTEN NEM LEITE.');
    expect(known.alerts, isEmpty);
    expect(known.status, AllergenCheckStatus.safe);
  });

  test('retorna seguro quando nenhum ingrediente conflita', () async {
    final result = await _engine([_milk, _egg])('Água, açúcar e sal.');

    expect(result.status, AllergenCheckStatus.safe);
    expect(result.alerts, isEmpty);
  });

  test('não classifica como seguro sem restrições cadastradas', () async {
    final result = await _engine([])('Leite, açúcar e sal.');

    expect(result.status, AllergenCheckStatus.noRestrictions);
  });

  test('usa os alergênicos declarados nas tags do produto', () async {
    final checkProduct = _useCase([_milk, _soy, _egg]);

    final result = await checkProduct(
      const Product(
        barcode: '1',
        ingredientsText: 'Lait entier, sucre.',
        allergenTags: ['en:milk'],
        traceTags: ['en:soybeans'],
      ),
    );

    expect(result.status, AllergenCheckStatus.containsAllergen);
    expect(result.alerts.map((alert) => alert.allergy), [_milk, _soy]);
    expect(result.alerts.map((alert) => alert.isTrace), [false, true]);
  });

  test('não classifica como seguro só com tags e sem ingredientes', () async {
    final result = await _useCase([_egg])(
      const Product(barcode: '1', allergenTags: ['en:milk']),
    );

    expect(result.status, AllergenCheckStatus.insufficientData);
  });

  test('sinaliza dados insuficientes quando não há ingredientes', () async {
    final engine = _engine([_milk]);

    for (final ingredients in [null, '', '   ', '--', '12']) {
      final result = await engine(ingredients);
      expect(result.status, AllergenCheckStatus.insufficientData);
    }
  });
}
