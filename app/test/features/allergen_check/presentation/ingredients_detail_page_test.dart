import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/breakdown_ingredients.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/ingredients_detail_page.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/profile/domain/entities/allergy.dart';

const _lactose = Allergy(code: 'lactose', name: 'Lactose');
const _soy = Allergy(code: 'soy', name: 'Soja');

const _chocolate = Product(
  barcode: '7891000100103',
  name: 'Chocolate ao Leite',
  brand: 'Lacta',
  ingredientsText: 'Açúcar, leite em pó integral, soro de leite em pó.',
);

const _breakdown = IngredientsBreakdown(
  ingredients: [
    IngredientLine(name: 'Açúcar'),
    IngredientLine(
      name: 'Leite em pó integral',
      mark: IngredientMark.allergen,
      allergy: _lactose,
      matchedTerm: 'Leite',
    ),
    IngredientLine(
      name: 'Soro de leite em pó',
      mark: IngredientMark.allergen,
      allergy: _lactose,
      matchedTerm: 'Leite',
    ),
    IngredientLine(
      name: 'Leite integral',
      mark: IngredientMark.trace,
      allergy: _lactose,
      matchedTerm: 'Leite',
    ),
    IngredientLine(
      name: 'Emulsificante lecitina de soja',
      mark: IngredientMark.outsideProfile,
      allergy: _soy,
      matchedTerm: 'Soja',
    ),
  ],
  declaration: 'Contém leite e soja. Pode conter trigo.',
  declared: [
    DeclaredAllergen(name: 'Leite', inProfile: true),
    DeclaredAllergen(name: 'Glúten', inProfile: true, isTrace: true),
    DeclaredAllergen(name: 'Soja', inProfile: false),
  ],
);

void main() {
  Future<void> pumpPage(
    WidgetTester tester, {
    Product product = _chocolate,
    AllergenCheckStatus status = AllergenCheckStatus.containsAllergen,
    IngredientsBreakdownLoader? load,
  }) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: IngredientsDetailPage(
          product: product,
          status: status,
          loadBreakdown: load ?? (_) async => _breakdown,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mostra o produto, a legenda e o veredito', (tester) async {
    await pumpPage(tester);

    expect(find.text('Ingredientes'), findsOneWidget);
    expect(find.text('Chocolate ao Leite'), findsOneWidget);
    expect(
      find.text('Lacta · Contém alergênico do seu perfil'),
      findsOneWidget,
    );
    expect(find.text('Contém alergênico seu'), findsOneWidget);
    expect(find.text('Traços'), findsOneWidget);
    expect(find.text('Fora do seu perfil'), findsOneWidget);
  });

  testWidgets('cada ingrediente diz o que tem do perfil', (tester) async {
    await pumpPage(tester);

    expect(find.text('Açúcar'), findsOneWidget);
    expect(find.text('Leite em pó integral'), findsOneWidget);
    // Começa pelo termo: só o nome da restrição.
    expect(find.text('Lactose'), findsOneWidget);
    expect(find.text('Lactose · contém leite'), findsOneWidget);
    expect(find.text('Lactose · traços'), findsOneWidget);
    expect(find.text('Soja · fora do seu perfil'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(
      find.bySemanticsLabel(
        RegExp('^Contém alergênico seu.*Soro de leite em pó', dotAll: true),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('mostra o que o fabricante declarou', (tester) async {
    await pumpPage(tester);

    expect(find.text('Declarado pelo fabricante'), findsOneWidget);
    expect(
      find.text('Contém leite e soja. Pode conter trigo.'),
      findsOneWidget,
    );
    expect(find.text('Leite'), findsOneWidget);
    expect(find.text('Glúten (traços)'), findsOneWidget);
    expect(find.text('Soja'), findsOneWidget);
  });

  testWidgets('sem declaração, esconde o quadro do fabricante', (tester) async {
    await pumpPage(
      tester,
      load: (_) async => const IngredientsBreakdown(
        ingredients: [IngredientLine(name: 'Arroz')],
      ),
    );

    expect(find.text('Arroz'), findsOneWidget);
    expect(find.text('Declarado pelo fabricante'), findsNothing);
  });

  testWidgets('se a análise falhar, mostra a lista como está', (tester) async {
    await pumpPage(tester, load: (_) => Future.error(StateError('falhou')));

    expect(find.text(_chocolate.ingredientsText), findsOneWidget);
  });

  testWidgets('produto sem nome usa o código ou "Produto digitado"', (
    tester,
  ) async {
    await pumpPage(
      tester,
      product: const Product(barcode: '123', ingredientsText: 'Arroz'),
      status: AllergenCheckStatus.safe,
    );
    expect(find.text('Código 123'), findsOneWidget);
    expect(find.text('Nada do seu perfil'), findsWidgets);

    await pumpPage(
      tester,
      product: const Product(barcode: '', ingredientsText: 'Arroz'),
    );
    expect(find.text('Produto digitado'), findsOneWidget);
  });
}
