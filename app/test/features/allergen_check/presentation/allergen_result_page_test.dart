import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_alert.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/allergen_result_page.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/profile/domain/entities/allergy.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';

const _barcode = '7891000100103';
const _gluten = Allergy(id: 1, code: 'gluten', name: 'Glúten');
const _lactose = Allergy(id: 2, code: 'lactose', name: 'Lactose');
const _profile = UserProfile(
  id: 1,
  name: 'Ana',
  allergies: [_gluten, _lactose],
);
const _chocolate = Product(
  barcode: _barcode,
  name: 'Chocolate ao Leite',
  brand: 'Lacta',
  ingredientsText: 'Açúcar, leite em pó, soro de leite.',
);

BarcodeCheck _check(
  AllergenCheckStatus status, {
  Product? product = _chocolate,
  List<AllergenAlert> alerts = const [],
}) => (
  product: product,
  result: AllergenCheckResult(status: status, alerts: alerts),
);

void main() {
  late List<({String name, String brand, String ingredientsText})> submissions;
  Object? popped;

  setUp(() {
    submissions = [];
    popped = 'aberta';
  });

  Future<void> pumpPage(
    WidgetTester tester,
    BarcodeCheck? check, {
    Future<BarcodeCheck> Function()? future,
    UserProfile? profile = _profile,
    bool canSubmit = true,
    Completer<BarcodeCheck>? pendingSubmission,
    Object? submitError,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(412, 917);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<BarcodeCheck> submit({
      required String barcode,
      required String name,
      required String brand,
      required String ingredientsText,
    }) async {
      submissions.add((
        name: name,
        brand: brand,
        ingredientsText: ingredientsText,
      ));
      if (submitError != null) throw submitError;
      if (pendingSubmission != null) return pendingSubmission.future;
      return _check(
        AllergenCheckStatus.safe,
        product: Product(
          barcode: barcode,
          name: name,
          ingredientsText: ingredientsText,
        ),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                popped = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => AllergenResultPage(
                      barcode: _barcode,
                      checkBarcode: (scanned) {
                        expect(scanned, _barcode);
                        return future?.call() ?? Future.value(check);
                      },
                      profile: profile,
                      onSubmitIngredients: canSubmit ? submit : null,
                    ),
                  ),
                );
              },
              child: const Text('Ler'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ler'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  testWidgets('vermelho lista o alergênico, o que está livre e o aviso', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _check(
        AllergenCheckStatus.containsAllergen,
        alerts: const [
          AllergenAlert(allergy: _lactose, matchedTerms: ['Leite', 'Soro']),
        ],
      ),
    );

    expect(find.text('CONTÉM ALERGÊNICO'), findsOneWidget);
    expect(find.text('Chocolate ao Leite'), findsOneWidget);
    expect(find.text('Lacta'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Verificado para'), findsOneWidget);
    expect(find.text('Por que é vermelho'), findsOneWidget);
    expect(find.text('Contém: leite, soro.'), findsOneWidget);
    expect(find.text('Não contém. Sem traços declarados.'), findsOneWidget);
    expect(
      find.text('"Leite" é lactose com outro nome no rótulo.'),
      findsOneWidget,
    );
  });

  testWidgets('amarelo de traços explica o risco', (tester) async {
    await pumpPage(
      tester,
      _check(
        AllergenCheckStatus.traces,
        alerts: const [
          AllergenAlert(
            allergy: _gluten,
            matchedTerms: ['Trigo'],
            isTrace: true,
          ),
        ],
      ),
    );

    expect(find.text('ATENÇÃO: PODE CONTER'), findsOneWidget);
    expect(find.text('Por que é amarelo'), findsOneWidget);
    expect(
      find.text('Pode conter traços. O rótulo cita: trigo.'),
      findsOneWidget,
    );
    expect(find.textContaining('Na dúvida, nunca verde.'), findsOneWidget);
  });

  testWidgets('verde mostra os ingredientes e volta ao ler outro produto', (
    tester,
  ) async {
    await pumpPage(tester, _check(AllergenCheckStatus.safe));

    expect(find.text('SEGURO PARA VOCÊ'), findsOneWidget);
    expect(find.text('Por que é verde'), findsOneWidget);
    expect(find.text('Não contém. Sem traços declarados.'), findsNWidgets(2));

    await tester.tap(find.text('Ver ingredientes'));
    await tester.pumpAndSettle();
    expect(find.text('Açúcar, leite em pó, soro de leite.'), findsOneWidget);
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ler outro produto'));
    await tester.pumpAndSettle();
    expect(popped, isNull);
  });

  testWidgets('produto não encontrado permite digitar os ingredientes', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _check(AllergenCheckStatus.insufficientData, product: null),
    );

    expect(find.text('NÃO ESTÁ NA BASE'), findsOneWidget);
    expect(find.text('Produto não encontrado'), findsOneWidget);
    expect(find.text('Código $_barcode'), findsOneWidget);
    expect(find.text('O que fazer agora'), findsOneWidget);

    await tester.tap(find.text('Digitar ingredientes do rótulo'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nome do produto (opcional)'),
      'Biscoito',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Ingredientes'),
      'Farinha de arroz e sal',
    );
    await tester.tap(find.text('Analisar e compartilhar'));
    await tester.pumpAndSettle();

    expect(submissions, [
      (name: 'Biscoito', brand: '', ingredientsText: 'Farinha de arroz e sal'),
    ]);
    expect(find.text('SEGURO PARA VOCÊ'), findsOneWidget);
    expect(find.text('Biscoito'), findsOneWidget);
  });

  testWidgets('produto sem ingredientes mantém o nome e a marca', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _check(
        AllergenCheckStatus.insufficientData,
        product: const Product(
          barcode: _barcode,
          name: 'Granola',
          brand: 'Mãe Terra',
        ),
      ),
    );

    expect(find.text('SEM INGREDIENTES NA BASE'), findsOneWidget);
    expect(find.text('Granola'), findsOneWidget);

    await tester.tap(find.text('Digitar ingredientes do rótulo'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Ingredientes'),
      'Aveia, mel',
    );
    await tester.tap(find.text('Analisar e compartilhar'));
    await tester.pumpAndSettle();

    expect(submissions.single.name, 'Granola');
    expect(submissions.single.brand, 'Mãe Terra');
  });

  testWidgets('perfil sem restrições leva para o perfil', (tester) async {
    await pumpPage(
      tester,
      _check(AllergenCheckStatus.noRestrictions),
      profile: null,
    );

    expect(find.text('PERFIL SEM RESTRIÇÕES'), findsOneWidget);
    expect(find.text('Verificado para'), findsNothing);

    await tester.tap(find.text('Montar perfil'));
    await tester.pumpAndSettle();
    expect(popped, isTrue);
  });

  testWidgets('mostra carregando até a análise terminar', (tester) async {
    final pending = Completer<BarcodeCheck>();
    await pumpPage(tester, null, future: () => pending.future, settle: false);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Ler outro produto'), findsNothing);

    pending.complete(_check(AllergenCheckStatus.safe));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('SEGURO PARA VOCÊ'), findsOneWidget);
  });

  testWidgets('falha na análise nunca vira verde e oferece digitar', (
    tester,
  ) async {
    final pending = Completer<BarcodeCheck>();
    await pumpPage(tester, null, future: () => pending.future, settle: false);

    pending.completeError(StateError('sem rede'));
    await tester.pumpAndSettle();

    expect(find.text('NÃO ESTÁ NA BASE'), findsOneWidget);
    expect(find.text('SEGURO PARA VOCÊ'), findsNothing);
    expect(find.text('Produto não encontrado'), findsOneWidget);
    expect(find.text('Digitar ingredientes do rótulo'), findsOneWidget);
  });

  testWidgets('falha antes do primeiro frame não vira erro não tratado', (
    tester,
  ) async {
    await pumpPage(
      tester,
      null,
      future: () => Future<BarcodeCheck>.error(StateError('banco travado')),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('NÃO ESTÁ NA BASE'), findsOneWidget);
    expect(find.text('SEGURO PARA VOCÊ'), findsNothing);
  });

  const granola = Product(
    barcode: _barcode,
    name: 'Granola',
    brand: 'Mãe Terra',
  );

  Future<void> submitIngredients(WidgetTester tester) async {
    await tester.tap(find.text('Digitar ingredientes do rótulo'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Ingredientes'),
      'Aveia, mel',
    );
    await tester.tap(find.text('Analisar e compartilhar'));
  }

  testWidgets('falha ao enviar ingredientes mantém o produto conhecido', (
    tester,
  ) async {
    final submission = Completer<BarcodeCheck>();
    await pumpPage(
      tester,
      _check(AllergenCheckStatus.insufficientData, product: granola),
      pendingSubmission: submission,
    );

    await submitIngredients(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    submission.completeError(StateError('base indisponível'));
    await tester.pumpAndSettle();

    expect(submissions, hasLength(1));
    expect(find.text('SEM INGREDIENTES NA BASE'), findsOneWidget);
    expect(find.text('Granola'), findsOneWidget);
    expect(find.text('Mãe Terra'), findsOneWidget);
    expect(find.text('Produto não encontrado'), findsNothing);
    expect(find.text('SEGURO PARA VOCÊ'), findsNothing);
    expect(find.text('Digitar ingredientes do rótulo'), findsOneWidget);
  });

  testWidgets('falha imediata no envio também mantém o produto', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _check(AllergenCheckStatus.insufficientData, product: granola),
      submitError: StateError('base indisponível'),
    );

    await submitIngredients(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('SEM INGREDIENTES NA BASE'), findsOneWidget);
    expect(find.text('Granola'), findsOneWidget);
  });

  testWidgets('falha no envio de produto inexistente segue sem dados', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _check(AllergenCheckStatus.insufficientData, product: null),
      submitError: StateError('base indisponível'),
    );

    await submitIngredients(tester);
    await tester.pumpAndSettle();

    expect(find.text('NÃO ESTÁ NA BASE'), findsOneWidget);
    expect(find.text('Produto não encontrado'), findsOneWidget);
  });

  testWidgets('cancelar o formulário mantém o resultado atual', (tester) async {
    await pumpPage(
      tester,
      _check(AllergenCheckStatus.insufficientData, product: null),
    );

    await tester.tap(find.text('Digitar ingredientes do rótulo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(submissions, isEmpty);
    expect(find.text('Digite os ingredientes'), findsNothing);
    expect(find.text('NÃO ESTÁ NA BASE'), findsOneWidget);
  });

  testWidgets('formulário não envia ingredientes vazios', (tester) async {
    await pumpPage(
      tester,
      _check(AllergenCheckStatus.insufficientData, product: null),
    );

    await tester.tap(find.text('Digitar ingredientes do rótulo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Analisar e compartilhar'));
    await tester.pumpAndSettle();

    expect(submissions, isEmpty);
    expect(
      find.text('Digite os ingredientes do rótulo antes de analisar.'),
      findsOneWidget,
    );
  });

  testWidgets('sem callback de contribuição esconde o botão de digitar', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _check(AllergenCheckStatus.insufficientData, product: null),
      canSubmit: false,
    );

    expect(find.text('O que fazer agora'), findsOneWidget);
    expect(find.text('Digitar ingredientes do rótulo'), findsNothing);
  });

  testWidgets('produto sem nome nem marca mostra o código', (tester) async {
    await pumpPage(
      tester,
      _check(
        AllergenCheckStatus.safe,
        product: const Product(
          barcode: _barcode,
          name: '   ',
          brand: '  ',
          ingredientsText: 'Arroz.',
        ),
      ),
    );

    expect(find.text('Produto sem nome'), findsOneWidget);
    expect(find.text('Código $_barcode'), findsOneWidget);
  });

  testWidgets('produto analisado só por tags não oferece ver ingredientes', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _check(
        AllergenCheckStatus.containsAllergen,
        product: const Product(
          barcode: _barcode,
          name: 'Biscoito',
          allergenTags: ['en:gluten'],
        ),
        alerts: const [
          AllergenAlert(allergy: _gluten, matchedTerms: ['Glúten']),
        ],
      ),
    );

    expect(find.text('Por que é vermelho'), findsOneWidget);
    expect(find.text('Ver ingredientes'), findsNothing);
  });

  testWidgets('sem perfil, os motivos vêm dos próprios alertas', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _check(
        AllergenCheckStatus.containsAllergen,
        alerts: const [
          AllergenAlert(allergy: _lactose, matchedTerms: ['Lactose']),
        ],
      ),
      profile: null,
    );

    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Verificado para'), findsNothing);
    expect(find.text('Contém: lactose.'), findsOneWidget);
    expect(find.text('Glúten'), findsNothing);
    expect(find.textContaining('Não contém'), findsNothing);
  });

  testWidgets('perfil que ignora traços não promete ausência de traços', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _check(AllergenCheckStatus.safe),
      profile: _profile.copyWith(warnAboutTraces: false),
    );

    expect(find.text('Não contém.'), findsNWidgets(2));
    expect(find.textContaining('Sem traços declarados'), findsNothing);
  });

  testWidgets('botão voltar do cabeçalho fecha o resultado', (tester) async {
    await pumpPage(tester, _check(AllergenCheckStatus.safe));

    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();

    expect(find.byType(AllergenResultPage), findsNothing);
    expect(popped, isNull);
  });

  testWidgets('tela pequena rola sem overflow', (tester) async {
    await pumpPage(
      tester,
      _check(
        AllergenCheckStatus.containsAllergen,
        alerts: const [
          AllergenAlert(allergy: _lactose, matchedTerms: ['Leite', 'Soro']),
        ],
      ),
    );
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.textContaining('com outro nome no rótulo'),
      100,
    );
    expect(find.textContaining('com outro nome no rótulo'), findsOneWidget);
  });
}
