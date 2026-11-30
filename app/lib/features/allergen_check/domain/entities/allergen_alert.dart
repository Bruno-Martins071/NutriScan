import '../../../profile/domain/entities/allergy.dart';

class AllergenAlert {
  const AllergenAlert({
    required this.allergy,
    required this.matchedTerms,
    this.isTrace = false,
  });

  final Allergy allergy;
  final List<String> matchedTerms;
  final bool isTrace;
}
