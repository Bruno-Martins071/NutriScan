import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/find_typed_allergens.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/ingredients_entry_page.dart';
import 'package:nutriscan/features/profile/domain/entities/allergy.dart';

const _emptyError = 'Digite os ingredientes do rótulo antes de analisar.';
const _findDelay = Duration(milliseconds: 300);

void main() {
  late List<TypedIngredients?> results;

  setUp(() => results = []);

  /// Abre a tela por cima de outra, como no app, para ver o que ela devolve.
  Future<void> openPage(
    WidgetTester tester, {
    String initialName = '',
    String initialIngredients = '',
    bool shares = false,
    TypedAllergensFinder? findAllergens,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await IngredientsEntryPage.open(
                context,
                initialName: initialName,
                initialIngredients: initialIngredients,
                shares: shares,
                findAllergens: findAllergens,
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Finder nameField() => find.byKey(IngredientsEntryPage.nameFieldKey);
  Finder ingredientsField() =>
      find.byKey(IngredientsEntryPage.ingredientsFieldKey);

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.text('Analisar ingredientes'));
    await tester.pumpAndSettle();
  }

  testWidgets('mostra a tela do protótipo', (tester) async {
    await openPage(tester);

    expect(find.text('Digitar ingredientes'), findsOneWidget);
    expect(find.byTooltip('Voltar'), findsOneWidget);
    expect(find.text('Nome do produto (opcional)'), findsOneWidget);
    expect(find.text('Ingredientes'), findsOneWidget);
    expect(find.text('Separe por vírgula'), findsOneWidget);
    expect(find.text('0 / 2000'), findsOneWidget);
    expect(
      find.text('Analisado no aparelho · não vai para a base'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(ingredientsField()).focusNode?.hasFocus,
      isTrue,
    );
  });

  testWidgets('contador fica na ponta direita do campo', (tester) async {
    tester.view.physicalSize = const Size(800, 1280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openPage(tester);

    expect(
      tester.getRect(find.text('0 / 2000')).right,
      tester.getRect(ingredientsField()).right,
    );
  });

  testWidgets('com código conhecido avisa que compartilha', (tester) async {
    await openPage(tester, shares: true, initialName: 'Granola');

    expect(tester.widget<TextField>(nameField()).controller?.text, 'Granola');
    expect(
      find.text(
        'Analisado no aparelho · compartilhado com quem ler este produto',
      ),
      findsOneWidget,
    );
  });

  testWidgets('revisão abre com a lista e já busca os alergênicos', (
    tester,
  ) async {
    final queries = <String>[];
    await openPage(
      tester,
      initialIngredients: 'Fibras, grãos',
      findAllergens: (text) async {
        queries.add(text);
        return const [];
      },
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Fibras, grãos'), findsOneWidget);
    expect(find.text('13 / 2000'), findsOneWidget);
    expect(queries, ['Fibras, grãos']);

    await tester.tap(find.text('Analisar ingredientes'));
    await tester.pumpAndSettle();
    expect(results.single?.ingredientsText, 'Fibras, grãos');
  });

  testWidgets('devolve nome e ingredientes sem espaços nas pontas', (
    tester,
  ) async {
    await openPage(tester);

    await tester.enterText(nameField(), '  Biscoito  ');
    await tester.enterText(ingredientsField(), '\n Farinha de arroz, sal. ');
    await submit(tester);

    expect(results, [
      (name: 'Biscoito', ingredientsText: 'Farinha de arroz, sal.'),
    ]);
    expect(find.byType(IngredientsEntryPage), findsNothing);
  });

  testWidgets('nome é opcional e palavra de três letras basta', (tester) async {
    await openPage(tester);

    await tester.enterText(ingredientsField(), 'Açú');
    await submit(tester);

    expect(results, [(name: '', ingredientsText: 'Açú')]);
  });

  for (final invalid in ['', '   ', '12, 30g', 'é, ou', '---']) {
    testWidgets('bloqueia ingredientes sem palavra: "$invalid"', (
      tester,
    ) async {
      await openPage(tester);

      await tester.enterText(ingredientsField(), invalid);
      await submit(tester);

      expect(results, isEmpty);
      expect(find.text(_emptyError), findsOneWidget);
    });
  }

  testWidgets('erro some assim que a pessoa volta a digitar', (tester) async {
    await openPage(tester);

    await submit(tester);
    expect(find.text(_emptyError), findsOneWidget);

    await tester.enterText(ingredientsField(), 'L');
    await tester.pump();
    expect(find.text(_emptyError), findsNothing);
  });

  testWidgets('voltar não devolve nada', (tester) async {
    await openPage(tester);

    await tester.enterText(ingredientsField(), 'Farinha de trigo');
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });

  testWidgets('conta os caracteres e limita a 2000', (tester) async {
    await openPage(tester);

    await tester.enterText(ingredientsField(), 'Arroz, sal');
    await tester.pump();
    expect(find.text('10 / 2000'), findsOneWidget);

    await tester.enterText(ingredientsField(), 'a' * 2100);
    await tester.pump();
    expect(
      tester.widget<TextField>(ingredientsField()).controller?.text.length,
      2000,
    );
    expect(tester.widget<TextField>(nameField()).maxLength, 80);
  });

  group('encontrado enquanto você digita', () {
    const gluten = Allergy(code: 'gluten', name: 'Glúten');
    const soy = Allergy(code: 'soy', name: 'Soja');
    const egg = Allergy(code: 'egg', name: 'Ovo');

    testWidgets('mostra as tags do perfil, de traços e de fora dele', (
      tester,
    ) async {
      final queries = <String>[];
      await openPage(
        tester,
        findAllergens: (text) async {
          queries.add(text);
          return const [
            TypedAllergen(
              allergy: gluten,
              excerpt: 'farinha de trigo',
              inProfile: true,
            ),
            TypedAllergen(
              allergy: egg,
              excerpt: 'ovo',
              inProfile: true,
              isTrace: true,
            ),
            TypedAllergen(allergy: soy, excerpt: 'soja', inProfile: false),
          ];
        },
      );
      expect(find.text('Encontrado enquanto você digita'), findsNothing);

      await tester.enterText(ingredientsField(), 'Farinha de trigo');
      await tester.pump(_findDelay);

      expect(queries, ['Farinha de trigo']);
      expect(find.text('Encontrado enquanto você digita'), findsOneWidget);
      expect(find.text('Glúten · farinha de trigo'), findsOneWidget);
      expect(find.text('Ovo · pode conter'), findsOneWidget);
      expect(find.text('Soja · não está no seu perfil'), findsOneWidget);
    });

    testWidgets('busca só depois que a pessoa para de digitar', (tester) async {
      final queries = <String>[];
      await openPage(
        tester,
        findAllergens: (text) async {
          queries.add(text);
          return const [];
        },
      );

      await tester.enterText(ingredientsField(), 'Arr');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(ingredientsField(), 'Arroz');
      await tester.pump(_findDelay);

      expect(queries, ['Arroz']);
      expect(
        find.text('Nenhum alergênico reconhecido até agora.'),
        findsOneWidget,
      );
    });

    testWidgets('sem palavra no campo, esconde o quadro', (tester) async {
      await openPage(tester, findAllergens: (_) async => const []);

      await tester.enterText(ingredientsField(), 'Arroz');
      await tester.pump(_findDelay);
      expect(find.text('Encontrado enquanto você digita'), findsOneWidget);

      await tester.enterText(ingredientsField(), '');
      await tester.pump(_findDelay);
      expect(find.text('Encontrado enquanto você digita'), findsNothing);
    });
  });
}
