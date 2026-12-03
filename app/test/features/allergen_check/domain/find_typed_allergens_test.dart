import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/data/repositories/allergen_repository_impl.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_product_allergens.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/find_typed_allergens.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';

import '../../profile/fakes/fake_profile_repository.dart';

void main() {
  FindTypedAllergens finder(UserProfile? profile) {
    final repository = FakeProfileRepository(profile: profile);
    return FindTypedAllergens(
      repository,
      CheckProductAllergens(repository, AllergenRepositoryImpl()),
    );
  }

  List<String> labels(List<TypedAllergen> found) => [
    for (final item in found)
      '${item.allergy.name} · ${item.inProfile ? item.excerpt : 'fora'}'
          '${item.isTrace ? ' (traços)' : ''}',
  ];

  final glutenAndLactose = UserProfile(
    allergies: [fakeDefaultAllergies[0], fakeDefaultAllergies[1]],
  );

  test('acha o que está no perfil e o que está fora dele', () async {
    // Texto do protótipo no Figma.
    final found = await finder(glutenAndLactose)(
      'Farinha de trigo enriquecida com ferro e ácido fólico, açúcar, '
      'gordura vegetal, soro de leite em pó, cacau em pó, amido, sal, '
      'emulsificante lecitina de soja, fermentos químicos, aromatizante.',
    );

    expect(labels(found), [
      'Glúten · farinha de trigo',
      'Lactose · soro de leite',
      'Leite (proteína) · fora',
      'Soja · fora',
    ]);
  });

  test('traços do perfil vêm antes do que está fora dele', () async {
    final found = await finder(glutenAndLactose)(
      'Amendoim torrado. Pode conter trigo.',
    );

    expect(labels(found), ['Glúten · trigo (traços)', 'Amendoim · fora']);
  });

  test('o trecho tira "contém" e para no "e" entre ingredientes', () async {
    final found = await finder(glutenAndLactose)(
      'Açúcar, xarope de glicose de milho e trigo. Contém leite.',
    );

    expect(found.map((item) => item.excerpt), ['trigo', 'leite', 'leite']);
  });

  test('o trecho fica com até quatro palavras, sem "de" solto', () async {
    final found = await finder(glutenAndLactose)(
      'Biscoito de massa folhada de farinha de trigo.',
    );

    expect(found.single.excerpt, 'farinha de trigo');
  });

  test('sem perfil, tudo fica como fora dele', () async {
    final found = await finder(null)('Soja e amendoim');

    expect(found.every((item) => !item.inProfile), isTrue);
    expect(found.map((item) => item.allergy.name), ['Amendoim', 'Soja']);
  });

  test('texto em branco não consulta nada', () async {
    expect(await finder(glutenAndLactose)('  '), isEmpty);
  });
}
