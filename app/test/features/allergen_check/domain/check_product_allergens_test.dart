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
const _lactose = Allergy(code: 'lactose', name: 'Lactose');

Future<AllergenCheckResult> Function(String? ingredients) _engine(
  List<Allergy> allergies,
) {
  final checkProduct = _useCase(allergies);
  return (ingredients) => checkProduct(
    ingredients == null
        ? null
        : Product(barcode: '1', ingredientsText: ingredients),
  );
}

CheckProductAllergens _useCase(List<Allergy> allergies) {
  return CheckProductAllergens(
    _FakeProfileRepository(UserProfile(allergies: allergies)),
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

  test('derivados de leite alertam leite e lactose', () async {
    for (final (allergy, text) in [
      (_milk, 'Açúcar, lactose.'),
      (_lactose, 'Açúcar, whey.'),
    ]) {
      final result = await _engine([allergy])(text);
      expect(
        result.status,
        AllergenCheckStatus.containsAllergen,
        reason: '${allergy.name}: $text',
      );
    }
  });

  group('produto zero lactose', () {
    Future<AllergenCheckStatus> status(
      Allergy allergy,
      String text, {
      List<String> tags = const [],
    }) async {
      final result = await _useCase([allergy])(
        Product(barcode: '1', ingredientsText: text, allergenTags: tags),
      );
      return result.status;
    }

    test('declarado sem lactose libera o leite só para lactose', () async {
      const text = 'Leite integral zero lactose, enzima lactase.';

      expect(
        await status(_lactose, text, tags: ['en:milk']),
        AllergenCheckStatus.safe,
      );
      expect(await status(_milk, text), AllergenCheckStatus.containsAllergen);
      expect(
        await status(_lactose, 'Leite desnatado deslactosado, açúcar.'),
        AllergenCheckStatus.safe,
      );
    });

    test('só a enzima lactase fica amarelo para lactose', () async {
      // Rótulo real da base embutida.
      const text =
          'Leite, enzima lactase, citrato trissódico, trifosfato '
          'pentassódico. Glicose. Sem glúten.';

      final result = await _useCase([_lactose])(
        const Product(
          barcode: '1',
          ingredientsText: text,
          allergenTags: ['en:milk'],
        ),
      );
      expect(result.status, AllergenCheckStatus.traces);
      expect(result.alerts.single.matchedTerms, ['Leite', 'Enzima lactase']);
      expect(await status(_milk, text), AllergenCheckStatus.containsAllergen);
    });

    test('lactose declarada continua vermelho', () async {
      for (final text in [
        'Leite, enzima lactase. Contém lactose.',
        'Leite zero lactose, lactose.',
        'Leite integral, açúcar.',
      ]) {
        expect(
          await status(_lactose, text),
          AllergenCheckStatus.containsAllergen,
          reason: text,
        );
      }
    });
  });

  test('manteiga de cacau e leites vegetais não são leite', () async {
    for (final allergy in [_lactose, _milk]) {
      for (final text in [
        'Açúcar, massa de cacau, manteiga de cacau.',
        'Água, leite de coco, sal.',
        'Bebida: leite de soja, açúcar.',
        'Manteiga vegetal, leite de amêndoas.',
      ]) {
        final result = await _engine([allergy])(text);
        expect(result.alerts, isEmpty, reason: '${allergy.name}: $text');
      }
      for (final text in [
        'Açúcar, manteiga de cacau, leite em pó.',
        'Manteiga, sal.',
        'Creme de leite, doce de leite.',
      ]) {
        expect(
          (await _engine([allergy])(text)).status,
          AllergenCheckStatus.containsAllergen,
          reason: '${allergy.name}: $text',
        );
      }
    }
  });

  test('"Leite" digitado vale como a alergia ao leite da lista', () async {
    final engine = _engine([const Allergy(name: 'leite', isCustom: true)]);
    for (final text in [
      'Açúcar, lactose.',
      'Açúcar, manteiga, sal.',
      'Açúcar, whey.',
      'Arroz, caseinato de sódio.',
    ]) {
      expect(
        (await engine(text)).status,
        AllergenCheckStatus.containsAllergen,
        reason: text,
      );
    }

    final tagged = await _useCase([
      const Allergy(name: 'APLV', isCustom: true),
    ])(const Product(barcode: '1', allergenTags: ['en:milk']));
    expect(tagged.status, AllergenCheckStatus.containsAllergen);
  });

  test('diz quais ingredientes não reconheceu, como foram escritos', () async {
    final engine = _engine([_gluten]);

    final unknown = await engine('Fibras, GRÃOS e arroz.');
    expect(unknown.status, AllergenCheckStatus.insufficientData);
    expect(unknown.unrecognized, ['fibras', 'grãos']);
    expect(unknown.incomplete, isFalse);

    final partial = await engine('Arroz, sal, etc.');
    expect(partial.incomplete, isTrue);

    final known = await engine('Arroz, sal');
    expect(known.status, AllergenCheckStatus.safe);
    expect(known.unrecognized, isEmpty);
  });

  test(
    'reconhece formas de ingrediente conhecido e ignora declarações',
    () async {
      final gluten = _engine([_gluten]);
      for (final text in [
        // Leite condensado Italac (7898080640413), lido no emulador.
        'Leite semidesnatado, açúcar, leite em pó integral, lactose',
        'Arroz, sal. ALÉRGICOS: CONTÉM LEITE E DERIVADOS. SEM GLÚTEN.',
        'Creme de leite, soro de leite em pó, leite pasteurizado integral.',
        'Tomate, cebola, alho, ácido cítrico e amendoim torrado.',
      ]) {
        expect(
          (await gluten(text)).status,
          AllergenCheckStatus.safe,
          reason: text,
        );
      }
      expect(
        (await _engine([_lactose])('Creme de leite, sal.')).status,
        AllergenCheckStatus.containsAllergen,
      );
    },
  );

  test(
    'aditivo que pode esconder alergênico continua travando o verde',
    () async {
      final result = await _engine([_gluten])(
        'Sal, aromatizante, amido modificado.',
      );

      expect(result.status, AllergenCheckStatus.insufficientData);
      expect(result.unrecognized, ['aromatizante', 'amido modificado']);
    },
  );

  test('classifica "pode conter" como traços', () async {
    final result = await _engine([_soy])(
      'Farinha de arroz, sal. Pode conter soja e amendoim.',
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

  group('origem dos dados (RNF16)', () {
    Future<AllergenCheckResult> analyze(
      List<Allergy> allergies,
      String ingredients,
      ProductSource source,
    ) => _useCase(allergies)(
      Product(barcode: '1', ingredientsText: ingredients, source: source),
    );

    test(
      'base colaborativa sem alergênico fica amarela, nunca verde',
      () async {
        final result = await analyze(
          [_milk],
          'Farinha de arroz, sal.',
          ProductSource.community,
        );

        expect(result.status, AllergenCheckStatus.unverified);
        expect(result.alerts, isEmpty);
      },
    );

    test('base colaborativa com alergênico continua vermelha', () async {
      final result = await analyze(
        [_milk],
        'Farinha de arroz, leite.',
        ProductSource.community,
      );

      expect(result.status, AllergenCheckStatus.containsAllergen);
    });

    test('base colaborativa com traços continua amarela', () async {
      final result = await analyze(
        [_soy],
        'Farinha de arroz. Pode conter soja.',
        ProductSource.community,
      );

      expect(result.status, AllergenCheckStatus.traces);
    });

    test('oficial e digitado pela própria pessoa podem ficar verdes', () async {
      for (final source in [
        ProductSource.official,
        ProductSource.typedByUser,
      ]) {
        final result = await analyze([_milk], 'Farinha de arroz, sal.', source);
        expect(result.status, AllergenCheckStatus.safe, reason: source.name);
      }
    });
  });

  group('rótulo real', () {
    test('lê parênteses, função do aditivo e código INS', () async {
      final result = await _engine([_egg])(
        'Açúcar, cacau em pó, minerais (carbonato de cálcio e ferro), '
        'vitaminas (vitamina C (ácido L-ascórbico), B6 e B12), '
        'emulsificante lecitina de girassol, regulador de acidez ácido '
        'cítrico (INS 330), corante natural de urucum e conservador '
        'sorbato de potássio.',
      );

      expect(result.status, AllergenCheckStatus.safe);
    });

    test(
      'farinha enriquecida com ferro e ácido fólico é reconhecida',
      () async {
        final result = await _engine([_egg])(
          'Farinha de trigo enriquecida com ferro e ácido fólico, açúcar, sal '
          'e fermentos químicos: bicarbonato de sódio e bicarbonato de amônio.',
        );

        expect(result.status, AllergenCheckStatus.safe);
      },
    );

    test('óleo vegetal só impede o verde para quem pode ser afetado', () async {
      const label = 'Batata, óleo vegetal e sal.';

      final soy = await _engine([_soy])(label);
      final gluten = await _engine([_gluten])(label);

      expect(soy.status, AllergenCheckStatus.insufficientData);
      expect(soy.unrecognized, ['óleo vegetal']);
      expect(gluten.status, AllergenCheckStatus.safe);
    });

    test('amido sem origem impede o verde para glúten, não para ovo', () async {
      const label = 'Açúcar, amido modificado e maltodextrina.';

      final gluten = await _engine([_gluten])(label);
      final egg = await _engine([_egg])(label);

      expect(gluten.status, AllergenCheckStatus.insufficientData);
      expect(gluten.unrecognized, ['amido modificado', 'maltodextrina']);
      expect(egg.status, AllergenCheckStatus.safe);
    });

    test('origem incerta bloqueia restrição personalizada', () async {
      final result = await _engine([_yellowDye])('Batata, óleo vegetal e sal.');

      expect(result.status, AllergenCheckStatus.insufficientData);
    });

    test('aroma e função sem o nome do aditivo impedem o verde', () async {
      final aroma = await _engine([_egg])(
        'Açúcar, cacau e aroma natural de baunilha.',
      );
      final dye = await _engine([_egg])('Açúcar, cacau e corante.');

      expect(aroma.status, AllergenCheckStatus.insufficientData);
      expect(aroma.unrecognized, ['aroma natural de baunilha']);
      expect(dye.status, AllergenCheckStatus.insufficientData);
      expect(dye.unrecognized, ['corante']);
    });

    test('ricota e farinha de rosca contam como leite e glúten', () async {
      final milk = await _engine([_milk])('Ricota fresca, sal e orégano.');
      final gluten = await _engine([_gluten])(
        'Frango, farinha de rosca e sal.',
      );

      expect(milk.status, AllergenCheckStatus.containsAllergen);
      expect(gluten.status, AllergenCheckStatus.containsAllergen);
    });
  });
}
