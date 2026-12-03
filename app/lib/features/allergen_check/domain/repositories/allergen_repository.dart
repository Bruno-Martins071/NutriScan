abstract interface class AllergenRepository {
  Future<Map<String, List<String>>> getAllergenTerms();

  Future<Map<String, List<String>>> getAllergenTags();

  Future<Map<String, String>> getAllergenTagNames();

  Future<List<String>> getKnownIngredients();

  Future<Map<String, Set<String>>> getAmbiguousIngredients();
}
