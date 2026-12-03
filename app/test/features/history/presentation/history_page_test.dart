import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_alert.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/allergen_result_page.dart';
import 'package:nutriscan/features/history/domain/entities/history_entry.dart';
import 'package:nutriscan/features/history/presentation/pages/history_page.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';

import '../../profile/fakes/fake_profile_repository.dart';
import 'fake_history_repository.dart';

const _chocolateCode = '7891000100103';

/// Itens do protótipo com código, como as leituras gravadas pelo scanner.
List<HistoryEntry> _scannedEntries() => [
  for (final entry in prototypeEntries())
    HistoryEntry(
      id: entry.id,
      productName: entry.productName,
      brand: entry.brand,
      verdict: entry.verdict,
      scannedAt: entry.scannedAt,
      barcode: entry.productName == 'Chocolate ao Leite 90 g'
          ? _chocolateCode
          : '78900000000${entry.id}',
    ),
];

void main() {
  Future<void> openHistory(
    WidgetTester tester,
    FakeHistoryRepository repository, {
    Future<BarcodeCheck> Function(String barcode)? checkBarcode,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: HistoryPage(
          repository: repository,
          clock: () => testNow,
          checkBarcode: checkBarcode,
          profileRepository: FakeProfileRepository(
            profile: UserProfile(
              id: 1,
              name: 'Ana',
              allergies: [fakeDefaultAllergies[1]],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('tocar num item', () {
    late List<String> checked;

    Future<BarcodeCheck> checkChocolate(String barcode) async {
      checked.add(barcode);
      return (
        product: const Product(
          barcode: _chocolateCode,
          name: 'Chocolate ao Leite 90 g',
          brand: 'Lacta',
          ingredientsText: 'Açúcar, leite em pó.',
        ),
        result: AllergenCheckResult(
          status: AllergenCheckStatus.containsAllergen,
          alerts: [
            AllergenAlert(
              allergy: fakeDefaultAllergies[1],
              matchedTerms: const ['Leite'],
            ),
          ],
        ),
      );
    }

    setUp(() => checked = []);

    testWidgets('abre o resultado da leitura sem gravar outra', (tester) async {
      final repository = FakeHistoryRepository(entries: _scannedEntries());
      await openHistory(tester, repository, checkBarcode: checkChocolate);

      expect(
        find.text(
          'Guardado só neste aparelho. Toque para ver o resultado, '
          'deslize para apagar.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Chocolate ao Leite 90 g'));
      await tester.pumpAndSettle();

      expect(find.byType(AllergenResultPage), findsOneWidget);
      expect(checked, [_chocolateCode]);
      expect(find.text('CONTÉM ALERGÊNICO'), findsOneWidget);
      expect(find.text('Lido hoje às 09:32'), findsOneWidget);
      expect(find.text('Contém: leite.'), findsOneWidget);
      expect(repository.stored, hasLength(6));

      await tester.tap(find.text('Voltar ao histórico'));
      await tester.pumpAndSettle();

      expect(find.byType(AllergenResultPage), findsNothing);
      expect(find.text('Histórico'), findsOneWidget);
      expect(repository.stored, hasLength(6));
    });

    testWidgets('item sem código não abre o resultado', (tester) async {
      await openHistory(
        tester,
        FakeHistoryRepository(),
        checkBarcode: checkChocolate,
      );

      await tester.tap(find.text('Chocolate ao Leite 90 g'));
      await tester.pumpAndSettle();

      expect(find.byType(AllergenResultPage), findsNothing);
      expect(checked, isEmpty);
    });
  });

  testWidgets('lista agrupada por dia com selos do semáforo', (tester) async {
    await openHistory(tester, FakeHistoryRepository());

    expect(find.text('Histórico'), findsOneWidget);
    expect(
      find.text('Guardado só neste aparelho. Deslize para apagar.'),
      findsOneWidget,
    );
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('Ontem'), findsOneWidget);
    expect(find.text('Sáb, 21 nov'), findsOneWidget);
    expect(find.text('Biscoito de Arroz Integral'), findsOneWidget);
    expect(find.text('Camil · 09:41'), findsOneWidget);
    expect(find.text('Seguro'), findsNWidgets(3));
    expect(find.text('Contém alergênico'), findsNWidgets(2));
    expect(find.text('Atenção'), findsOneWidget);
  });

  testWidgets('deslizar apaga, mostra aviso e "Desfazer" devolve o item', (
    tester,
  ) async {
    final repository = FakeHistoryRepository();
    await openHistory(tester, repository);

    await tester.drag(
      find.text('Chocolate ao Leite 90 g'),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chocolate ao Leite 90 g'), findsNothing);
    expect(find.text('Chocolate ao Leite 90 g apagado'), findsOneWidget);
    expect(repository.stored, hasLength(5));

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    expect(find.text('Chocolate ao Leite 90 g'), findsOneWidget);
    expect(repository.stored, hasLength(6));

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('apagar o único item do dia remove o título do dia', (
    tester,
  ) async {
    final repository = FakeHistoryRepository(
      entries: prototypeEntries().take(3).toList(),
    );
    await openHistory(tester, repository);
    expect(find.text('Ontem'), findsOneWidget);

    await tester.drag(find.text('Granola Tradicional'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('Ontem'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('sem leituras mostra estado vazio', (tester) async {
    await openHistory(tester, FakeHistoryRepository(entries: []));

    expect(find.text('Nenhuma leitura ainda'), findsOneWidget);
  });

  testWidgets('erro ao carregar permite tentar de novo', (tester) async {
    final repository = FakeHistoryRepository(failOnLoad: true);
    await openHistory(tester, repository);

    expect(find.text('Não foi possível carregar o histórico.'), findsOneWidget);

    repository.failOnLoad = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Hoje'), findsOneWidget);
  });
}
