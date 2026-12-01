import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_alert.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/presentation/widgets/result_appearance.dart';
import 'package:nutriscan/features/allergen_check/presentation/widgets/result_header.dart';
import 'package:nutriscan/features/allergen_check/presentation/widgets/result_help_card.dart';
import 'package:nutriscan/features/allergen_check/presentation/widgets/result_reasons_card.dart';
import 'package:nutriscan/features/profile/domain/entities/allergy.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';

const _gluten = Allergy(id: 1, code: 'gluten', name: 'Glúten');
const _lactose = Allergy(id: 2, code: 'lactose', name: 'Lactose');
const _soy = Allergy(id: 3, code: 'soy', name: 'Soja');

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  group('ResultReasonsCard', () {
    Widget card({
      required AllergenCheckStatus status,
      List<AllergenAlert> alerts = const [],
      List<Allergy> allergies = const [_gluten, _lactose, _soy],
      bool checksTraces = true,
      VoidCallback? onShowIngredients,
    }) => ResultReasonsCard(
      title: 'Por que',
      result: AllergenCheckResult(status: status, alerts: alerts),
      allergies: allergies,
      checksTraces: checksTraces,
      onShowIngredients: onShowIngredients,
    );

    testWidgets('lista contém, traços e livres nessa ordem', (tester) async {
      await _pump(
        tester,
        card(
          status: AllergenCheckStatus.containsAllergen,
          alerts: const [
            AllergenAlert(
              allergy: _soy,
              matchedTerms: ['Lecitina de SOJA'],
              isTrace: true,
            ),
            AllergenAlert(allergy: _lactose, matchedTerms: ['Lactose']),
          ],
        ),
      );

      final lactose = tester.getTopLeft(find.text('Lactose'));
      final soy = tester.getTopLeft(find.text('Soja'));
      final gluten = tester.getTopLeft(find.text('Glúten'));
      expect(lactose.dy, lessThan(soy.dy));
      expect(soy.dy, lessThan(gluten.dy));

      expect(find.text('Contém: lactose.'), findsOneWidget);
      expect(
        find.text('Pode conter traços. O rótulo cita: lecitina de soja.'),
        findsOneWidget,
      );
      expect(find.text('Não contém. Sem traços declarados.'), findsOneWidget);
    });

    testWidgets('alergia com alerta não aparece como livre', (tester) async {
      await _pump(
        tester,
        card(
          status: AllergenCheckStatus.containsAllergen,
          allergies: const [_lactose],
          alerts: const [
            AllergenAlert(allergy: _lactose, matchedTerms: ['Lactose']),
          ],
        ),
      );

      expect(find.text('Lactose'), findsOneWidget);
      expect(find.textContaining('Não contém'), findsNothing);
    });

    testWidgets('avisa quando o alergênico aparece com outro nome', (
      tester,
    ) async {
      await _pump(
        tester,
        card(
          status: AllergenCheckStatus.containsAllergen,
          alerts: const [
            AllergenAlert(allergy: _lactose, matchedTerms: ['Lactose', 'Nata']),
          ],
        ),
      );

      expect(
        find.text('"Nata" é lactose com outro nome no rótulo.'),
        findsOneWidget,
      );
      expect(find.textContaining('Na dúvida, nunca verde.'), findsNothing);
    });

    testWidgets('termo igual ao nome, mesmo sem acento, não gera aviso', (
      tester,
    ) async {
      await _pump(
        tester,
        card(
          status: AllergenCheckStatus.containsAllergen,
          alerts: const [
            AllergenAlert(allergy: _gluten, matchedTerms: ['  GLUTEN ']),
          ],
        ),
      );

      expect(find.textContaining('com outro nome no rótulo'), findsNothing);
      expect(find.textContaining('Na dúvida, nunca verde.'), findsNothing);
    });

    testWidgets('traços com outro nome não geram aviso de perigo', (
      tester,
    ) async {
      await _pump(
        tester,
        card(
          status: AllergenCheckStatus.traces,
          alerts: const [
            AllergenAlert(
              allergy: _gluten,
              matchedTerms: ['Trigo'],
              isTrace: true,
            ),
          ],
        ),
      );

      expect(find.textContaining('com outro nome no rótulo'), findsNothing);
      expect(
        find.text(
          'Na dúvida, nunca verde. Você decide se o risco de traços é '
          'aceitável.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('verde sem alertas não mostra nenhum aviso', (tester) async {
      await _pump(tester, card(status: AllergenCheckStatus.safe));

      expect(find.text('Não contém. Sem traços declarados.'), findsNWidgets(3));
      expect(find.textContaining('com outro nome no rótulo'), findsNothing);
      expect(find.textContaining('Na dúvida'), findsNothing);
    });

    testWidgets('perfil que ignora traços não promete ausência de traços', (
      tester,
    ) async {
      await _pump(
        tester,
        card(status: AllergenCheckStatus.safe, checksTraces: false),
      );

      expect(find.text('Não contém.'), findsNWidgets(3));
      expect(find.textContaining('Sem traços declarados'), findsNothing);
    });

    testWidgets('lista vazia de alergias mostra só o título', (tester) async {
      await _pump(
        tester,
        card(status: AllergenCheckStatus.safe, allergies: const []),
      );

      expect(find.text('Por que'), findsOneWidget);
      expect(find.textContaining('Não contém'), findsNothing);
    });

    testWidgets('"Ver ingredientes" só aparece com callback e o dispara', (
      tester,
    ) async {
      var taps = 0;
      await _pump(tester, card(status: AllergenCheckStatus.safe));
      expect(find.text('Ver ingredientes'), findsNothing);

      await _pump(
        tester,
        card(status: AllergenCheckStatus.safe, onShowIngredients: () => taps++),
      );
      await tester.tap(find.text('Ver ingredientes'));

      expect(taps, 1);
    });
  });

  group('ResultHeader', () {
    final appearance = ResultAppearance.of(
      AllergenCheckStatus.safe,
      productFound: true,
    );

    testWidgets('mostra inicial, nome e as alergias verificadas', (
      tester,
    ) async {
      await _pump(
        tester,
        ResultHeader(
          appearance: appearance,
          profile: const UserProfile(
            name: '  ana clara ',
            allergies: [_gluten, _lactose],
          ),
          onBack: () {},
        ),
      );

      expect(find.text('Resultado'), findsOneWidget);
      expect(find.text('Lido agora'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('ana clara'), findsOneWidget);
      expect(find.text('Verificado para'), findsOneWidget);
      expect(find.text('Glúten'), findsOneWidget);
      expect(find.text('Lactose'), findsOneWidget);
      expect(find.byIcon(Icons.person_rounded), findsNothing);
    });

    testWidgets('sem perfil usa ícone genérico e esconde as alergias', (
      tester,
    ) async {
      await _pump(
        tester,
        ResultHeader(appearance: appearance, profile: null, onBack: () {}),
      );

      expect(find.text('Perfil'), findsOneWidget);
      expect(find.byIcon(Icons.person_rounded), findsOneWidget);
      expect(find.text('Verificado para'), findsNothing);
    });

    testWidgets('perfil com nome em branco cai no rótulo padrão', (
      tester,
    ) async {
      await _pump(
        tester,
        ResultHeader(
          appearance: appearance,
          profile: const UserProfile(name: '   '),
          onBack: () {},
        ),
      );

      expect(find.text('Perfil'), findsOneWidget);
      expect(find.byIcon(Icons.person_rounded), findsOneWidget);
      expect(find.text('Verificado para'), findsNothing);
    });

    testWidgets('nome longo não estoura a linha do cabeçalho', (tester) async {
      await _pump(
        tester,
        ResultHeader(
          appearance: appearance,
          profile: const UserProfile(
            name: 'Maria Aparecida da Conceição Albuquerque',
          ),
          onBack: () {},
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('botão voltar é acessível e dispara o callback', (
      tester,
    ) async {
      var backs = 0;
      await _pump(
        tester,
        ResultHeader(
          appearance: appearance,
          profile: null,
          onBack: () => backs++,
        ),
      );

      await tester.tap(find.bySemanticsLabel('Voltar'));

      expect(backs, 1);
    });
  });

  group('ResultHelpCard', () {
    testWidgets('mostra a mensagem e dispara a ação', (tester) async {
      var actions = 0;
      await _pump(
        tester,
        ResultHelpCard(
          message: 'Digite os ingredientes.',
          actionLabel: 'Digitar',
          onAction: () => actions++,
        ),
      );

      expect(find.text('O que fazer agora'), findsOneWidget);
      expect(find.text('Digite os ingredientes.'), findsOneWidget);
      await tester.tap(find.text('Digitar'));
      expect(actions, 1);
    });

    testWidgets('sem ação esconde o botão', (tester) async {
      await _pump(
        tester,
        const ResultHelpCard(
          message: 'Sem conexão.',
          actionLabel: 'Digitar',
          onAction: null,
        ),
      );

      expect(find.text('Sem conexão.'), findsOneWidget);
      expect(find.text('Digitar'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
    });
  });
}
