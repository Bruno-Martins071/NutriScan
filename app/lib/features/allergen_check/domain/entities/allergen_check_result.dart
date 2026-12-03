import 'allergen_alert.dart';

enum AllergenCheckStatus {
  safe,
  traces,
  containsAllergen,
  insufficientData,
  noRestrictions,

  /// Nada da restrição foi encontrado, mas a lista veio da base colaborativa
  /// e ninguém conferiu com o rótulo: amarelo, nunca verde (RNF16).
  unverified,
}

class AllergenCheckResult {
  const AllergenCheckResult({
    required this.status,
    this.alerts = const [],
    this.unrecognized = const [],
    this.incomplete = false,
  });

  final AllergenCheckStatus status;
  final List<AllergenAlert> alerts;

  /// Ingredientes da lista que o motor não conhece e que, por isso, impedem
  /// o verde, como "fibras" ou "grãos".
  final List<String> unrecognized;

  /// A lista tem sinais de estar pela metade, como "etc." ou "não informado".
  final bool incomplete;
}
