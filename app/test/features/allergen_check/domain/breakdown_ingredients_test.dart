import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/data/repositories/allergen_repository_impl.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/breakdown_ingredients.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_product_allergens.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';

import '../../profile/fakes/fake_profile_repository.dart';

void main() {
  final glutenAndLactose = UserProfile(
    allergies: [fakeDefaultAllergies[0], fakeDefaultAllergies[1]],
  );

  Future<IngredientsBreakdown> breakdown(
    String text, {
    List<String> allergenTags = const [],
    List<String> traceTags = const [],
    UserProfile? profile,
  }) {
    final repository = FakeProfileRepository(
      profile: profile ?? glutenAndLactose,
    );
    final allergens = AllergenRepositoryImpl();
    return BreakdownIngredients(
      repository,
      allergens,
      CheckProductAllergens(repository, allergens),
    )(
      Product(
        barcode: '1',
        ingredientsText: text,
        allergenTags: allergenTags,
        traceTags: traceTags,
      ),
    );
  }

  List<String> lines(IngredientsBreakdown result) => [
    for (final line in result.ingredients)
      line.allergy == null
          ? '${line.name}: ${line.mark.name}'
          : '${line.name}: ${line.mark.name} ${line.allergy!.name}',
  ];

  test('marca cada ingrediente do rótulo do protótipo', () async {
    final result = await breakdown(
      'Açúcar, leite em pó integral, manteiga de cacau, massa de cacau, '
      'soro de leite em pó, gordura vegetal, emulsificante lecitina de soja '
      'e aromatizante. Contém leite e soja. Pode conter amendoim, castanhas '
      'e trigo.',
      allergenTags: ['en:milk', 'en:soybeans'],
      traceTags: ['en:peanuts', 'en:gluten'],
    );

    expect(lines(result), [
      'Açúcar: clear',
      'Leite em pó integral: allergen Lactose',
      'Manteiga de cacau: clear',
      'Massa de cacau: clear',
      'Soro de leite em pó: allergen Lactose',
      'Gordura vegetal: clear',
      'Emulsificante lecitina de soja: outsideProfile Soja',
      'Aromatizante: clear',
    ]);
    expect(
      result.declaration,
      'Contém leite e soja. Pode conter amendoim, castanhas e trigo.',
    );
    expect(
      [
        for (final item in result.declared)
          '${item.name} ${item.inProfile ? 'perfil' : 'fora'}'
              '${item.isTrace ? ' traços' : ''}',
      ],
      [
        'Leite perfil',
        'Glúten perfil traços',
        'Soja fora',
        'Amendoim fora traços',
      ],
    );
  });

  test('rótulo em caixa alta vira frase e tira "Ingredientes:"', () async {
    final result = await breakdown(
      'INGREDIENTES: FARINHA DE TRIGO ENRIQUECIDA COM FERRO E ÁCIDO FÓLICO, '
      'SAL. ALÉRGICOS: CONTÉM DERIVADOS DE TRIGO. NÃO CONTÉM LACTOSE. '
      'Ingredients: wheat flour, salt.',
    );

    expect(lines(result), [
      'Farinha de trigo enriquecida com ferro e ácido fólico: allergen Glúten',
      'Sal: clear',
    ]);
    expect(
      result.declaration,
      'Contém derivados de trigo. Não contém lactose.',
    );
    expect(result.declared.map((item) => item.name), ['Glúten']);
  });

  test('não corta dentro de parênteses nem em número decimal', () async {
    final result = await breakdown(
      'Minerais [cálcio (carbonato de cálcio) e ferro], vitamina B1 (0.5 mg), '
      'recheio (açúcar, leite).',
    );

    expect(result.ingredients.map((line) => line.name), [
      'Minerais [cálcio (carbonato de cálcio) e ferro]',
      'Vitamina B1 (0.5 mg)',
      'Recheio (açúcar, leite)',
    ]);
    expect(result.ingredients.last.mark, IngredientMark.allergen);
  });

  test(
    'com enzima lactase o leite fica como traços, igual à análise',
    () async {
      final result = await breakdown('Leite integral, enzima lactase.');

      expect(lines(result), [
        'Leite integral: trace Lactose',
        'Enzima lactase: clear',
      ]);
    },
  );

  test('sem tags, as declarações do texto viram as tags', () async {
    final result = await breakdown('Arroz, sal. Pode conter soja.');

    expect(result.declaration, 'Pode conter soja.');
    expect(result.declared.single.name, 'Soja');
    expect(result.declared.single.isTrace, isTrue);
    expect(result.declared.single.inProfile, isFalse);
  });

  test('sem declarações não há nada declarado', () async {
    final result = await breakdown('Arroz, sal');

    expect(result.declaration, isEmpty);
    expect(result.declared, isEmpty);
  });
}
