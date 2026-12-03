import '../../domain/repositories/allergen_repository.dart';
import '../datasources/local/allergen_tag_names.dart';
import '../datasources/local/allergen_tags.dart';
import '../datasources/local/allergen_terms.dart';

class AllergenRepositoryImpl implements AllergenRepository {
  @override
  Future<Map<String, List<String>>> getAllergenTerms() async => allergenTerms;

  @override
  Future<Map<String, List<String>>> getAllergenTags() async => allergenTags;

  @override
  Future<Map<String, String>> getAllergenTagNames() async => allergenTagNames;
}
