import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/presentation/widgets/ingredients_form.dart';

const _emptyError = 'Digite os ingredientes do rótulo antes de analisar.';

void main() {
  late List<({String name, String ingredients})> submissions;
  late int cancels;

  setUp(() {
    submissions = [];
    cancels = 0;
  });

  Future<void> pumpForm(WidgetTester tester, {String initialName = ''}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: IngredientsForm(
              initialName: initialName,
              onSubmit: (name, ingredients) =>
                  submissions.add((name: name, ingredients: ingredients)),
              onCancel: () => cancels++,
            ),
          ),
        ),
      ),
    );
  }

  Finder nameField() =>
      find.widgetWithText(TextField, 'Nome do produto (opcional)');
  Finder ingredientsField() => find.widgetWithText(TextField, 'Ingredientes');

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.text('Analisar e compartilhar'));
    await tester.pump();
  }

  testWidgets('preenche o nome inicial vindo do produto', (tester) async {
    await pumpForm(tester, initialName: 'Granola');

    expect(tester.widget<TextField>(nameField()).controller?.text, 'Granola');
  });

  testWidgets('envia nome e ingredientes sem espaços nas pontas', (
    tester,
  ) async {
    await pumpForm(tester);

    await tester.enterText(nameField(), '  Biscoito  ');
    await tester.enterText(ingredientsField(), '\n Farinha de arroz, sal. ');
    await submit(tester);

    expect(submissions, [
      (name: 'Biscoito', ingredients: 'Farinha de arroz, sal.'),
    ]);
    expect(find.text(_emptyError), findsNothing);
  });

  testWidgets('nome é opcional', (tester) async {
    await pumpForm(tester);

    await tester.enterText(ingredientsField(), 'Aveia');
    await submit(tester);

    expect(submissions, [(name: '', ingredients: 'Aveia')]);
  });

  testWidgets('aceita palavra acentuada de três letras', (tester) async {
    await pumpForm(tester);

    await tester.enterText(ingredientsField(), 'Açú');
    await submit(tester);

    expect(submissions.single.ingredients, 'Açú');
  });

  for (final invalid in ['', '   ', '12, 30g', 'é, ou', '---']) {
    testWidgets('bloqueia ingredientes sem palavra: "$invalid"', (
      tester,
    ) async {
      await pumpForm(tester);

      await tester.enterText(ingredientsField(), invalid);
      await submit(tester);

      expect(submissions, isEmpty);
      expect(find.text(_emptyError), findsOneWidget);
    });
  }

  testWidgets('erro some assim que a pessoa volta a digitar', (tester) async {
    await pumpForm(tester);

    await submit(tester);
    expect(find.text(_emptyError), findsOneWidget);

    await tester.enterText(ingredientsField(), 'L');
    await tester.pump();
    expect(find.text(_emptyError), findsNothing);
  });

  testWidgets('cancelar não envia nada', (tester) async {
    await pumpForm(tester);

    await tester.enterText(ingredientsField(), 'Farinha de trigo');
    await tester.tap(find.text('Cancelar'));
    await tester.pump();

    expect(cancels, 1);
    expect(submissions, isEmpty);
  });

  testWidgets('limita o tamanho dos campos', (tester) async {
    await pumpForm(tester);

    expect(tester.widget<TextField>(nameField()).maxLength, 80);
    expect(tester.widget<TextField>(ingredientsField()).maxLength, 2000);
  });
}
