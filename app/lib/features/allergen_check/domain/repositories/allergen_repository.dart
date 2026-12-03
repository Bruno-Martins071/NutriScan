abstract interface class AllergenRepository {
  Future<Map<String, List<String>>> getAllergenTerms();

  Future<Map<String, List<String>>> getAllergenTags();
}
