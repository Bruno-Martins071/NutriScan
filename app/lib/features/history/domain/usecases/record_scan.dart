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

    await _historyRepository.addEntry(
      HistoryEntry(
        productName: product.name.trim().isEmpty
            ? 'Código ${product.barcode}'
            : product.name.trim(),
        brand: product.brand.trim(),
        verdict: verdict,
        scannedAt: _clock(),
        barcode: product.barcode,
      ),
    );
  }

  HistoryVerdict? _verdictFor(AllergenCheckStatus status) {
    return switch (status) {
      AllergenCheckStatus.safe => HistoryVerdict.safe,
      AllergenCheckStatus.containsAllergen => HistoryVerdict.containsAllergen,
      AllergenCheckStatus.traces ||
      AllergenCheckStatus.insufficientData => HistoryVerdict.attention,
      AllergenCheckStatus.noRestrictions => null,
    };
  }
}
