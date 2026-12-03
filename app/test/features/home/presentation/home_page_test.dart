import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/core/routing/app_routes.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/allergen_result_page.dart';
import 'package:nutriscan/features/home/presentation/pages/home_page.dart';
import 'package:nutriscan/features/home/presentation/widgets/camera_preview_background.dart';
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
      scan(tester, '7896000000001');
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

      scan(tester, '7896000000001');
      await tester.pumpAndSettle();

      expect(find.byType(AllergenResultPage), findsOneWidget);
      expect(checked, [barcode, '7896000000001']);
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
}
