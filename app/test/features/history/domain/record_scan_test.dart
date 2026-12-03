import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/history/domain/entities/history_entry.dart';
import 'package:nutriscan/features/history/domain/usecases/record_scan.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';

import '../presentation/fake_history_repository.dart';

void main() {
  const product = Product(
    barcode: '7891000100103',
    name: 'Chocolate ao Leite',
    brand: 'Lacta',
  );

  late FakeHistoryRepository repository;
  late RecordScan recordScan;

  setUp(() {
    repository = FakeHistoryRepository(entries: []);
    recordScan = RecordScan(repository, clock: () => testNow);
  });

  Future<HistoryEntry?> record(
    AllergenCheckStatus status, {
    Product? scanned = product,
  }) async {
    await recordScan(
      product: scanned,
      result: AllergenCheckResult(status: status),
    );
    return repository.stored.firstOrNull;
  }

  test('registra a leitura com os dados do produto', () async {
    final entry = await record(AllergenCheckStatus.containsAllergen);

    expect(entry?.productName, 'Chocolate ao Leite');
    expect(entry?.brand, 'Lacta');
    expect(entry?.barcode, '7891000100103');
    expect(entry?.scannedAt, testNow);
    expect(entry?.verdict, HistoryVerdict.containsAllergen);
  });

  test('converte o resultado do motor no selo do histórico', () async {
    expect(
      (await record(AllergenCheckStatus.safe))?.verdict,
      HistoryVerdict.safe,
    );
    repository.stored = [];
    expect(
      (await record(AllergenCheckStatus.traces))?.verdict,
      HistoryVerdict.attention,
    );
    repository.stored = [];
    expect(
      (await record(AllergenCheckStatus.insufficientData))?.verdict,
      HistoryVerdict.attention,
    );
    repository.stored = [];
    expect(
      (await record(AllergenCheckStatus.unverified))?.verdict,
      HistoryVerdict.attention,
    );
  });

  test('usa o código de barras quando o produto não tem nome', () async {
    final entry = await record(
      AllergenCheckStatus.safe,
      scanned: const Product(barcode: '123'),
    );

    expect(entry?.productName, 'Código 123');
  });

  test(
    'não registra produto não encontrado nem perfil sem restrições',
    () async {
      expect(
        await record(AllergenCheckStatus.insufficientData, scanned: null),
        isNull,
      );
      expect(await record(AllergenCheckStatus.noRestrictions), isNull);
    },
  );
}
