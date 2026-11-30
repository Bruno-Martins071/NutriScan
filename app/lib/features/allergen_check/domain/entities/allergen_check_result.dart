import 'allergen_alert.dart';

enum AllergenCheckStatus {
  safe,
  traces,
  containsAllergen,
  insufficientData,
  noRestrictions,
}

class AllergenCheckResult {
  const AllergenCheckResult({required this.status, this.alerts = const []});

  final AllergenCheckStatus status;
  final List<AllergenAlert> alerts;
}
