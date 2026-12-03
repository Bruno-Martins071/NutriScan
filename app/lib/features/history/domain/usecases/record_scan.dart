import '../../../allergen_check/domain/entities/allergen_check_result.dart';
import '../../../product/domain/entities/product.dart';
import '../entities/history_entry.dart';
import '../repositories/history_repository.dart';

class RecordScan {
  RecordScan(this._historyRepository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final HistoryRepository _historyRepository;
  final DateTime Function() _clock;

  Future<void> call({
    required Product? product,
    required AllergenCheckResult result,
  }) async {
    final verdict = _verdictFor(result.status);
    if (product == null || verdict == null) return;

    final barcode = product.barcode.trim();
    await _historyRepository.addEntry(
      HistoryEntry(
        productName: _nameFor(product.name.trim(), barcode),
        brand: product.brand.trim(),
        verdict: verdict,
        scannedAt: _clock(),
        // Ingredientes digitados sem código não têm como ser reabertos.
        barcode: barcode.isEmpty ? null : barcode,
      ),
    );
  }

  String _nameFor(String name, String barcode) {
    if (name.isNotEmpty) return name;
    return barcode.isEmpty ? 'Produto digitado' : 'Código $barcode';
  }

  HistoryVerdict? _verdictFor(AllergenCheckStatus status) {
    return switch (status) {
      AllergenCheckStatus.safe => HistoryVerdict.safe,
      AllergenCheckStatus.containsAllergen => HistoryVerdict.containsAllergen,
      AllergenCheckStatus.traces ||
      AllergenCheckStatus.insufficientData ||
      AllergenCheckStatus.unverified => HistoryVerdict.attention,
      AllergenCheckStatus.noRestrictions => null,
    };
  }
}
