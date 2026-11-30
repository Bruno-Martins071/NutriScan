import '../../../../core/utils/text_normalizer.dart';
import '../../../product/domain/entities/product.dart';
import '../../../profile/domain/entities/allergy.dart';
import '../../../profile/domain/entities/restriction_suggestion.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import '../entities/allergen_alert.dart';
import '../entities/allergen_check_result.dart';
import '../repositories/allergen_repository.dart';

class CheckProductAllergens {
  CheckProductAllergens(this._profileRepository, this._allergenRepository);

  final ProfileRepository _profileRepository;
  final AllergenRepository _allergenRepository;

  static const String _negationMarker = 'nao contem';
  static final RegExp _markers = RegExp(
    '$_negationMarker|pode conter|tracos de',
  );

  Future<AllergenCheckResult> call(Product? product) async {
    const insufficientData = AllergenCheckResult(
      status: AllergenCheckStatus.insufficientData,
    );
    if (product == null) return insufficientData;

    final text = TextNormalizer.normalize(product.ingredientsText);
    final hasIngredients = RegExp(r'[a-z]{3,}').hasMatch(text);
    if (!hasIngredients &&
        product.allergenTags.isEmpty &&
        product.traceTags.isEmpty) {
      return insufficientData;
    }

    final profile = await _profileRepository.getProfile();
    if (profile == null || profile.allergies.isEmpty) {
      return const AllergenCheckResult(
        status: AllergenCheckStatus.noRestrictions,
      );
    }

    final terms = await _allergenRepository.getAllergenTerms();
    final tags = await _allergenRepository.getAllergenTags();
    final suggestions = await _profileRepository.getRestrictionSuggestions();
    final (:contains, :traces) = _splitDeclarations(text);

    final alerts = <AllergenAlert>[];
    for (final allergy in profile.allergies) {
      final allergyTerms = _termsFor(allergy, terms, suggestions);
      final allergyTags = tags[allergy.code] ?? const <String>[];

      final found = _matchedTerms(contains, allergyTerms);
      if (found.isNotEmpty || allergyTags.any(product.allergenTags.contains)) {
        alerts.add(
          AllergenAlert(
            allergy: allergy,
            matchedTerms: found.isEmpty ? [allergy.name] : found,
          ),
        );
        continue;
      }
      if (!profile.warnAboutTraces) continue;

      final foundTraces = _matchedTerms(traces, allergyTerms);
      if (foundTraces.isNotEmpty ||
          allergyTags.any(product.traceTags.contains)) {
        alerts.add(
          AllergenAlert(
            allergy: allergy,
            matchedTerms: foundTraces.isEmpty ? [allergy.name] : foundTraces,
            isTrace: true,
          ),
        );
      }
    }

    if (alerts.isEmpty) {
      return hasIngredients
          ? const AllergenCheckResult(status: AllergenCheckStatus.safe)
          : insufficientData;
    }
    return AllergenCheckResult(
      status: alerts.any((alert) => !alert.isTrace)
          ? AllergenCheckStatus.containsAllergen
          : AllergenCheckStatus.traces,
      alerts: alerts,
    );
  }

  ({String contains, String traces}) _splitDeclarations(String text) {
    final contains = StringBuffer();
    final traces = StringBuffer();

    for (final sentence in text.split(RegExp('[.;]'))) {
      StringBuffer? target = contains;
      var start = 0;
      for (final marker in _markers.allMatches(sentence)) {
        target?.write('${sentence.substring(start, marker.start)} | ');
        target = marker.group(0) == _negationMarker ? null : traces;
        start = marker.end;
      }
      target?.write('${sentence.substring(start)} | ');
    }
    return (contains: contains.toString(), traces: traces.toString());
  }

  List<String> _termsFor(
    Allergy allergy,
    Map<String, List<String>> terms,
    List<RestrictionSuggestion> suggestions,
  ) {
    final known = terms[allergy.code];
    if (known != null) return known;

    final name = TextNormalizer.normalize(allergy.name);
    final aliases = suggestions
        .where(
          (suggestion) => TextNormalizer.normalize(suggestion.name) == name,
        )
        .expand((suggestion) => suggestion.aliases);
    return [allergy.name, ...aliases];
  }

  List<String> _matchedTerms(String text, List<String> terms) {
    return terms.where((term) {
      final normalized = RegExp.escape(TextNormalizer.normalize(term));
      if (normalized.isEmpty) return false;
      return RegExp(
        '(?<![a-z0-9])(?<!sem |zero |isento de |livre de )'
        '$normalized(s|es)?(?![a-z0-9])',
      ).hasMatch(text);
    }).toList();
  }
}
