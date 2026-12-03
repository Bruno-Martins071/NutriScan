import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/core/routing/app_routes.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/allergen_result_page.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/ingredients_entry_page.dart';
import 'package:nutriscan/features/home/presentation/pages/home_page.dart';
import 'package:nutriscan/features/home/presentation/widgets/camera_preview_background.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/profile/domain/entities/allergy.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';

import '../../profile/fakes/fake_profile_repository.dart';

Future<BarcodeCheck> _noCheck(String barcode) async => (
  product: null,
  result: const AllergenCheckResult(
    status: AllergenCheckStatus.insufficientData,
  ),
);

Future<BarcodeCheck> _noSubmission({
  required String barcode,
  required String name,
  required String brand,
  required String ingredientsText,
}) => _noCheck(barcode);

void main() {
  testWidgets('HomePage exibe os elementos principais do Figma', (
    tester,
  ) async {
    final repository = FakeProfileRepository(
      profile: const UserProfile(
        id: 1,
        name: 'Ana',
        allergies: [
          Allergy(id: 1, code: 'gluten', name: 'Glúten'),
          Allergy(id: 2, code: 'lactose', name: 'Lactose'),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          repository: repository,
          checkBarcode: _noCheck,
          submitIngredients: _noSubmission,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Offline · base local'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('Glúten · Lactose'), findsNWidgets(2));
    expect(
      find.text('Aponte para o código de barras ou QR Code'),
      findsOneWidget,
    );
    expect(
      find.text('A leitura começa sozinha. Nada para tocar.'),
      findsOneWidget,
    );
    expect(find.textContaining('Digitar ingredientes'), findsOneWidget);
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
  });

  testWidgets('pede para montar o perfil quando nenhum foi salvo', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          repository: FakeProfileRepository(),
          checkBarcode: _noCheck,
          submitIngredients: _noSubmission,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Monte seu perfil'), findsNWidgets(2));
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
  });

  group('leitura do código', () {
    const barcode = '7891000100103';
    late List<String> checked;
    late AllergenCheckStatus status;

    setUp(() {
      checked = [];
      status = AllergenCheckStatus.insufficientData;
    });

    Future<BarcodeCheck> check(String scanned) async {
      checked.add(scanned);
      return (product: null, result: AllergenCheckResult(status: status));
    }

    Future<void> pumpHome(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          routes: {
            AppRoutes.profile: (_) =>
                const Scaffold(body: Text('Tela de perfil')),
          },
          home: HomePage(
            repository: FakeProfileRepository(),
            checkBarcode: check,
            submitIngredients: _noSubmission,
          ),
        ),
      );
      await tester.pump();
    }

    void scan(WidgetTester tester, String value) {
      tester
          .widget<CameraPreviewBackground>(
            find.byType(CameraPreviewBackground, skipOffstage: false),
          )
          .onBarcodeDetected!(value);
    }

    testWidgets('abre o resultado e a página checa o código lido uma vez', (
      tester,
    ) async {
      await pumpHome(tester);

      scan(tester, barcode);
      await tester.pumpAndSettle();

      expect(find.byType(AllergenResultPage), findsOneWidget);
      expect(find.text('NÃO ESTÁ NA BASE'), findsOneWidget);
      expect(checked, [barcode]);
    });

    testWidgets('ignora novas leituras enquanto o resultado está aberto', (
      tester,
    ) async {
      await pumpHome(tester);

      scan(tester, barcode);
      scan(tester, barcode);
      await tester.pumpAndSettle();
      scan(tester, '7896000000002');
      await tester.pumpAndSettle();

      expect(find.byType(AllergenResultPage), findsOneWidget);
      expect(checked, [barcode]);
    });

    testWidgets('volta a ler depois de fechar o resultado', (tester) async {
      await pumpHome(tester);

      scan(tester, barcode);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ler outro produto'));
      await tester.pumpAndSettle();
      expect(find.byType(AllergenResultPage), findsNothing);

      scan(tester, '7896000000002');
      await tester.pumpAndSettle();

      expect(find.byType(AllergenResultPage), findsOneWidget);
      expect(checked, [barcode, '7896000000002']);
    });

    testWidgets('QR Code com GS1 Digital Link abre o produto', (tester) async {
      await pumpHome(tester);

      scan(tester, 'https://id.gs1.org/01/0$barcode');
      await tester.pumpAndSettle();

      expect(find.byType(AllergenResultPage), findsOneWidget);
      expect(checked, [barcode]);
    });

    testWidgets('QR Code que não é de produto avisa uma vez e segue lendo', (
      tester,
    ) async {
      await pumpHome(tester);

      for (var i = 0; i < 3; i++) {
        scan(tester, 'https://www.marca.com.br/promocao');
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('não identifica um produto'), findsOneWidget);
      expect(find.byType(AllergenResultPage), findsNothing);
      expect(checked, isEmpty);

      scan(tester, barcode);
      await tester.pumpAndSettle();
      expect(checked, [barcode]);
    });

    testWidgets('perfil sem restrições leva à tela de perfil', (tester) async {
      status = AllergenCheckStatus.noRestrictions;
      await pumpHome(tester);

      scan(tester, barcode);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Montar perfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Montar perfil'));
      await tester.pumpAndSettle();

      expect(find.text('Tela de perfil'), findsOneWidget);
    });
  });

  group('botão "Digitar ingredientes"', () {
    late List<({String barcode, String name, String ingredientsText})> sent;

    Future<BarcodeCheck> submit({
      required String barcode,
      required String name,
      required String brand,
      required String ingredientsText,
    }) async {
      sent.add((
        barcode: barcode,
        name: name,
        ingredientsText: ingredientsText,
      ));
      return (
        product: Product(
          barcode: barcode,
          name: name,
          ingredientsText: ingredientsText,
        ),
        result: const AllergenCheckResult(
          status: AllergenCheckStatus.containsAllergen,
        ),
      );
    }

    Future<void> pumpHome(WidgetTester tester) async {
      sent = [];
      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            repository: FakeProfileRepository(),
            checkBarcode: _noCheck,
            submitIngredients: submit,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.textContaining('Digitar ingredientes'));
      await tester.pumpAndSettle();
    }

    testWidgets('abre a digitação e mostra o semáforo do que foi digitado', (
      tester,
    ) async {
      await pumpHome(tester);

      expect(find.byType(IngredientsEntryPage), findsOneWidget);

      await tester.enterText(
        find.byKey(IngredientsEntryPage.nameFieldKey),
        'Granola',
      );
      await tester.enterText(
        find.byKey(IngredientsEntryPage.ingredientsFieldKey),
        'Aveia, iogurte.',
      );
      expect(
        find.text('Analisado no aparelho · não vai para a base'),
        findsOneWidget,
      );
      await tester.tap(find.text('Analisar ingredientes'));
      await tester.pumpAndSettle();

      expect(find.byType(IngredientsEntryPage), findsNothing);
      expect(find.byType(AllergenResultPage), findsOneWidget);
      expect(find.text('CONTÉM ALERGÊNICO'), findsOneWidget);
      expect(find.text('Granola'), findsOneWidget);
      expect(find.text('Ingredientes digitados'), findsOneWidget);
      expect(sent, [
        (barcode: '', name: 'Granola', ingredientsText: 'Aveia, iogurte.'),
      ]);
    });

    testWidgets('voltar leva para a câmera sem analisar', (tester) async {
      await pumpHome(tester);

      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();

      expect(find.byType(IngredientsEntryPage), findsNothing);
      expect(find.byType(AllergenResultPage), findsNothing);
      expect(sent, isEmpty);
    });
  });
}
