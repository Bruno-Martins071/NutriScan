import '../../../../core/utils/text_normalizer.dart';

class RestrictionSuggestion {
  const RestrictionSuggestion({
    required this.name,
    this.aliases = const [],
    this.allergyCode,
  });

  final String name;
  final List<String> aliases;

  /// Alergia da lista padrão que este nome representa: quem digita "Leite"
  /// recebe "Leite (proteína)", com todos os sinônimos e as tags do Open Food
  /// Facts, e não só a palavra digitada.
  final String? allergyCode;

  bool isNamed(String text) {
    final normalized = TextNormalizer.normalize(text);
    return [
      name,
      ...aliases,
    ].any((term) => TextNormalizer.normalize(term) == normalized);
  }

  String? matchedTermFor(String query) {
    final normalizedQuery = TextNormalizer.normalize(query);
    if (normalizedQuery.isEmpty) return null;

    for (final term in [name, ...aliases]) {
      if (TextNormalizer.normalize(term).contains(normalizedQuery)) return term;
    }
    return null;
  }
}
