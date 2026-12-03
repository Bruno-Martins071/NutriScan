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
    'enzima lactase',
    'alho',
    'cebola',
    'tomate',
    'salsa',
    'água gaseificada',
    'ácido cítrico',
    'citrato de sódio',
    'cloreto de sódio',
    'cloreto de cálcio',
    'goma guar',
    'goma xantana',
    'carragena',
  ];
  static final RegExp _markers = RegExp(
    r'\b(nao (?:contem|ha|possui|inclui)|podem? conter|tracos de|contem|ha|possui|inclui|mas|porem|contudo|entretanto)\b',
  );
  // Manteiga de cacau é gordura vegetal e leite de coco não tem leite: sem
  // isso, todo chocolate amargo daria vermelho para lactose.
  static const Set<String> _dairyWords = {'leite', 'manteiga'};
  static const String _notDairy =
      r'(?! de (?:cacau|karite|coco|soja|amendoas?|aveia|arroz|castanhas?|'
      r'amendoim)\b| vegeta(?:l|is)\b)';
  static final RegExp _qualifiers = RegExp(
    r'(?: (?:novo|integral|refinado|desnatado|semidesnatado|em po|'
    r'pasteurizado|condensado|reconstituido|homogeneizado|uht|torrados?|'
    r'zero lactose|sem lactose|deslactosado))+$',
  );
  // "creme de leite" é leite; "amido de milho" é milho.
  static final RegExp _forms = RegExp(
    r'^(?:farinha|bebida|oleo|amido|creme|soro|doce|derivados) de ',
  );
  // Frases do rótulo que não são ingredientes: "Alérgicos: contém leite e
  // derivados. Sem glúten.".
  static final RegExp _notIngredient = RegExp(
    r'^(?:(?:sem|zero|isento de|livre de) .+|derivados)$',
  );
  static final RegExp _lactoseFree = RegExp(
    r'\b(?:zero|sem|isent[oa] de|livre de|nao contem) lactose\b|'
    r'\bdeslactosad[oa]s?\b',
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
    final contains = _splitDeclarations(text).contains;
    final alerts = await findAlerts(product, profile.allergies);

    if (alerts.isEmpty) {
      final ingredientText = contains.replaceAll(
        RegExp(r'\b(ingredientes?|alergenicos?|alergicos?)\b\s*:?'),
        '',
      );
      final entries = ingredientText
          .split(RegExp(r'[,|]|\be\b|\s+-\s+'))
          .map((entry) => entry.trim())
          .where((entry) => RegExp(r'[a-z0-9]').hasMatch(entry))
          .where((entry) => !_notIngredient.hasMatch(entry));
      final vocabulary = [
        ..._commonIngredients,
        ...terms.values.expand((v) => v),
      ];
      final unknown = [
        for (final entry in entries)
          if (!vocabulary.any(
            (term) =>
                TextNormalizer.normalize(term) ==
                entry
                    .trim()
                    .replaceFirst(_forms, '')
                    .replaceFirst(_qualifiers, ''),
          ))
            entry.trim(),
      ];
      final incomplete = _incomplete.hasMatch(text);
      if (!incomplete && entries.isNotEmpty && unknown.isEmpty) {
        return _safeOrUnverified(product);
      }
      return AllergenCheckResult(
        status: AllergenCheckStatus.insufficientData,
        unrecognized: _asWritten(product.ingredientsText, unknown),
        incomplete: incomplete,
      );
    }
    return AllergenCheckResult(
      status: alerts.any((alert) => !alert.isTrace)
          ? AllergenCheckStatus.containsAllergen
          : AllergenCheckStatus.traces,
      alerts: alerts,
    );
  }

  /// Alertas de [product] para [allergies], que podem ser outras além das
  /// do perfil: a tela de digitação mostra também o que não está nele.
  Future<List<AllergenAlert>> findAlerts(
    Product product,
    List<Allergy> allergies,
  ) async {
    final text = TextNormalizer.normalize(product.ingredientsText);
    final terms = await _allergenRepository.getAllergenTerms();
    final tags = await _allergenRepository.getAllergenTags();
    final suggestions = await _profileRepository.getRestrictionSuggestions();
    final (:contains, :traces) = _splitDeclarations(text);

    final alerts = <AllergenAlert>[];
    for (final allergy in allergies) {
      final code = _codeFor(allergy, suggestions);
      final allergyTerms = terms[code] ?? _customTermsFor(allergy, suggestions);
      final allergyTags = tags[code] ?? const <String>[];

      var found = _matchedTerms(contains, allergyTerms);
      var tagged = allergyTags.any(product.allergenTags.contains);
      final lactose = code == 'lactose' ? _lactoseLevel(text) : null;
      if (lactose != null) {
        // Leite e derivados não contam; "lactose" escrita como ingrediente,
        // ou em "contém lactose", continua contando.
        final dairy = found;
        found = [
          for (final term in found)
            if (TextNormalizer.normalize(term) == 'lactose') term,
        ];
        if (found.isEmpty && lactose == _LactoseLevel.reduced) {
          if (dairy.isNotEmpty || tagged) {
            alerts.add(
              AllergenAlert(
                allergy: allergy,
                matchedTerms: [
                  ...dairy.isEmpty ? [allergy.name] : dairy,
                  'Enzima lactase',
                ],
                isTrace: true,
              ),
            );
          }
          continue;
        }
        tagged = false;
      }
      if (found.isNotEmpty || tagged) {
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
    return alerts;
  }

  /// Devolve os ingredientes como a pessoa escreveu, com acento.
  static List<String> _asWritten(String original, List<String> normalized) {
    final written = {
      for (final part in original.toLowerCase().split(
        RegExp(r'[,|.;:]|\se\s|\s+-\s+'),
      ))
        TextNormalizer.normalize(part): part.trim(),
    };
    return {for (final entry in normalized) written[entry] ?? entry}
        .where((entry) => entry.isNotEmpty)
        .toList();
  }

  // Vermelho e amarelo valem para qualquer fonte; verde exige uma lista
  // oficial ou digitada pela própria pessoa (RNF16).
  AllergenCheckResult _safeOrUnverified(Product product) {
    return AllergenCheckResult(
      status: product.source == ProductSource.community
          ? AllergenCheckStatus.unverified
          : AllergenCheckStatus.safe,
    );
  }

  // Leite zero lactose lista "leite, enzima lactase" e deixa o "zero lactose"
  // na frente da embalagem. Só a enzima não diz se sobrou pouca ou nenhuma
  // lactose, então fica amarelo; a declaração explícita libera o leite.
  _LactoseLevel? _lactoseLevel(String text) {
    if (_lactoseFree.hasMatch(text)) return _LactoseLevel.free;
    if (RegExp(r'\blactase\b').hasMatch(text)) return _LactoseLevel.reduced;
    return null;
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

  // Perfis salvos antes de "Leite" virar a alergia da lista ainda guardam o
  // nome digitado como restrição personalizada.
  String? _codeFor(Allergy allergy, List<RestrictionSuggestion> suggestions) {
    return allergy.code ??
        suggestions
            .where((suggestion) => suggestion.allergyCode != null)
            .where((suggestion) => suggestion.isNamed(allergy.name))
            .firstOrNull
            ?.allergyCode;
  }

  List<String> _customTermsFor(
    Allergy allergy,
    List<RestrictionSuggestion> suggestions,
  ) {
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
      final notDairy = _dairyWords.contains(normalized) ? _notDairy : '';
      return RegExp(
        '(?<![a-z0-9])(?<!sem |zero |isento de |livre de )'
        '$normalized(s|es)?(?![a-z0-9])$notDairy',
      ).hasMatch(text);
    }).toList();
  }
}

enum _LactoseLevel { free, reduced }
