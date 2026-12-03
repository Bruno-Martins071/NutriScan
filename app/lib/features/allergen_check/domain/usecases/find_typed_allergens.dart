import 'dart:math';

import '../../../../core/utils/text_normalizer.dart';
import '../../../product/domain/entities/product.dart';
import '../../../profile/domain/entities/allergy.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import 'check_product_allergens.dart';

class TypedAllergen {
  const TypedAllergen({
    required this.allergy,
    required this.excerpt,
    required this.inProfile,
    this.isTrace = false,
  });

  final Allergy allergy;

  /// Trecho do texto que levou ao alerta, como "farinha de trigo".
  final String excerpt;
  final bool inProfile;
  final bool isTrace;
}

typedef TypedAllergensFinder = Future<List<TypedAllergen>> Function(
  String ingredientsText,
);

/// O que o motor reconhece enquanto a pessoa digita, inclusive alergênicos
/// fora do perfil, para ela ver que a lista está sendo lida.
class FindTypedAllergens {
  FindTypedAllergens(this._profileRepository, this._checkProduct);

  final ProfileRepository _profileRepository;
  final CheckProductAllergens _checkProduct;

  static const int _maxExcerptWords = 4;
  static const Set<String> _connectors = {
    'de',
    'do',
    'da',
    'dos',
    'das',
    'com',
    'em',
  };
  static final RegExp _declaration = RegExp(
    r'^(?:cont[eé]m|podem? conter|tra[cç]os de)\s+',
  );

  Future<List<TypedAllergen>> call(String ingredientsText) async {
    if (ingredientsText.trim().isEmpty) return const [];

    final mine = (await _profileRepository.getProfile())?.allergies ?? [];
    final myCodes = {for (final allergy in mine) allergy.code};
    final others = (await _profileRepository.getDefaultAllergies()).where(
      (allergy) => !myCodes.contains(allergy.code),
    );
    final alerts = await _checkProduct.findAlerts(
      Product(barcode: '', ingredientsText: ingredientsText),
      [...mine, ...others],
    );

    final found = [
      for (final alert in alerts)
        TypedAllergen(
          allergy: alert.allergy,
          excerpt: _excerpt(ingredientsText, alert.matchedTerms.first),
          inProfile: mine.contains(alert.allergy),
          isTrace: alert.isTrace,
        ),
    ];
    int rank(TypedAllergen item) => !item.inProfile
        ? 2
        : item.isTrace
        ? 1
        : 0;
    return found..sort((a, b) => rank(a) - rank(b));
  }

  static String _excerpt(String text, String term) {
    final needle = RegExp(
      '(?<![a-z0-9])(?<!sem |zero |isento de |livre de )'
      '${RegExp.escape(TextNormalizer.normalize(term))}(s|es)?(?![a-z0-9])',
    );
    for (final entry in text.toLowerCase().split(
      RegExp(r'[,;.:()\[\]]|\s+e\s+'),
    )) {
      final words = entry
          .trim()
          .replaceFirst(_declaration, '')
          .split(RegExp(r'\s+'));
      for (var end = 1; end <= words.length; end++) {
        final candidate = words.sublist(0, end).join(' ');
        if (needle.hasMatch(TextNormalizer.normalize(candidate))) {
          final excerpt = words.sublist(max(0, end - _maxExcerptWords), end);
          while (excerpt.length > 1 && _connectors.contains(excerpt.first)) {
            excerpt.removeAt(0);
          }
          return excerpt.join(' ');
        }
      }
    }
    return term.toLowerCase();
  }
}
