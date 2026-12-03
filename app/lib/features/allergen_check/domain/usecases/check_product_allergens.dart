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

  // Complementa os nomes do catálogo para reconhecer listas de ingredientes.
  // Texto sem um ingrediente identificável é inconclusivo.
  static const _commonIngredients = [
    'água',
    'sal',
    'açúcar',
    'arroz',
    'milho',
    'polvilho',
    'mandioca',
    'batata',
    'cacau',
    'óleo',
    'azeite',
    'feijão',
    'vinagre',
  ];
  static final RegExp _markers = RegExp(
    r'\b(nao (?:contem|ha|possui|inclui)|podem? conter|tracos de|contem|ha|possui|inclui|mas|porem|contudo|entretanto)\b',
  );
  // Sinais de que o texto é metadado ou de que falta parte da lista.
  static final RegExp _incomplete = RegExp(
    r'\b(nao (informad[oa]s?|declarad[oa]s?|disponivel|consta)|'
    r'sem (dados|informac(?:ao|oes))|desconhecid[oa]s?|indisponivel|'
    r'(?:outros|demais) ingredientes|a confirmar|incomplet[oa]s?|consult(?:e|ar) (?:o )?rotulo|etc)\b|\.{3}|…',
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
      final ingredientText = contains.replaceAll(
        RegExp(r'\b(ingredientes?|alergenicos?)\b'),
        '',
      );
      final entries = ingredientText
          .split(RegExp(r'[,|]|\be\b|\s+-\s+'))
          .where((entry) => RegExp(r'[a-z0-9]').hasMatch(entry));
      final vocabulary = [
        ..._commonIngredients,
        ...terms.values.expand((v) => v),
      ];
      return !_incomplete.hasMatch(text) &&
              entries.isNotEmpty &&
              entries.every((entry) {
                final ingredient = entry
                    .trim()
                    .replaceFirst(
                      RegExp(r'^(?:farinha|bebida|oleo|amido) de '),
                      '',
                    )
                    .replaceFirst(RegExp(r' (?:novo|integral|refinado)$'), '');
                return vocabulary.any(
                  (term) => TextNormalizer.normalize(term) == ingredient,
                );
              })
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
        target = switch (marker.group(0)) {
          final String marker when marker.startsWith('nao ') => null,
          'pode conter' || 'podem conter' || 'tracos de' => traces,
          _ => contains,
        };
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
