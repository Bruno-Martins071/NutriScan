import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import 'package:nutriscan/features/allergen_check/presentation/widgets/allergen_result_sheet.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';

const _barcode = '7891000100103';

BarcodeCheck _check(AllergenCheckStatus status, {Product? product}) =>
    (product: product, result: AllergenCheckResult(status: status));

void main() {
  late List<({String name, String brand, String ingredientsText})> submissions;

  setUp(() => submissions = []);

  Future<void> pumpSheet(WidgetTester tester, BarcodeCheck check) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AllergenResultSheet(
            barcode: _barcode,
            check: Future.value(check),
            onSubmitIngredients:
                ({
                  required barcode,
                  required name,
                  required brand,
                  required ingredientsText,
                }) async {
                  submissions.add((
                    name: name,
                    brand: brand,
                    ingredientsText: ingredientsText,
                  ));
                  return _check(
                    AllergenCheckStatus.safe,
                    product: Product(barcode: barcode, name: name),
                  );
                },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('produto não encontrado permite digitar os ingredientes', (
    tester,
  ) async {
    await pumpSheet(tester, _check(AllergenCheckStatus.insufficientData));

    expect(find.text('Código $_barcode'), findsOneWidget);
    await tester.tap(find.text('Digitar ingredientes'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Analisar e compartilhar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Digite os ingredientes do rótulo antes de analisar.'),
      findsOneWidget,
    );
    expect(submissions, isEmpty);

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
    expect(find.text('Seguro para o seu perfil'), findsOneWidget);
    expect(find.text('Biscoito'), findsOneWidget);
  });

  testWidgets('mantém nome e marca do produto que veio sem ingredientes', (
    tester,
  ) async {
    await pumpSheet(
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

    await tester.tap(find.text('Digitar ingredientes'));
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

  testWidgets('resultado conclusivo não oferece a digitação', (tester) async {
    await pumpSheet(
      tester,
      _check(
        AllergenCheckStatus.safe,
        product: const Product(barcode: _barcode, name: 'Granola'),
      ),
    );

    expect(find.text('Digitar ingredientes'), findsNothing);
  });
}
