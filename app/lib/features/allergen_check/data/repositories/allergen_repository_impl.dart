import '../../domain/repositories/allergen_repository.dart';
import '../datasources/local/allergen_tag_names.dart';
import '../datasources/local/allergen_tags.dart';
import '../datasources/local/allergen_terms.dart';
import '../datasources/local/known_ingredients.dart';

class AllergenRepositoryImpl implements AllergenRepository {
  @override
  Future<Map<String, List<String>>> getAllergenTerms() async => allergenTerms;

  @override
  Future<Map<String, List<String>>> getAllergenTags() async => allergenTags;

  @override
  Future<Map<String, String>> getAllergenTagNames() async => allergenTagNames;

  @override
  Future<List<String>> getKnownIngredients() async => knownIngredients;

  @override
  Future<Map<String, Set<String>>> getAmbiguousIngredients() async =>
      ambiguousIngredients;
}
