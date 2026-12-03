import '../../../product/domain/entities/product.dart';
import '../../../profile/domain/entities/allergy.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import '../entities/allergen_alert.dart';
import '../repositories/allergen_repository.dart';
import 'check_product_allergens.dart';

enum IngredientMark { clear, allergen, trace, outsideProfile }

class IngredientLine {
  const IngredientLine({
    required this.name,
    this.mark = IngredientMark.clear,
    this.allergy,
    this.matchedTerm,
  });

  final String name;
  final IngredientMark mark;
  final Allergy? allergy;
  final String? matchedTerm;
}

class DeclaredAllergen {
  const DeclaredAllergen({
    required this.name,
    required this.inProfile,
    this.isTrace = false,
  });

  final String name;
  final bool inProfile;
  final bool isTrace;
}

class IngredientsBreakdown {
  const IngredientsBreakdown({
    this.ingredients = const [],
    this.declaration = '',
    this.declared = const [],
  });

  final List<IngredientLine> ingredients;

  /// Frases do rótulo como "Contém leite. Pode conter trigo.".
  final String declaration;
  final List<DeclaredAllergen> declared;
}

typedef IngredientsBreakdownLoader = Future<IngredientsBreakdown> Function(
  Product product,
);

/// Separa a lista do rótulo em ingredientes e diz o que cada um tem do perfil.
class BreakdownIngredients {
  BreakdownIngredients(
    this._profileRepository,
    this._allergenRepository,
    this._checkProduct,
  );

  final ProfileRepository _profileRepository;
  final AllergenRepository _allergenRepository;
  final CheckProductAllergens _checkProduct;

  static final RegExp _ingredientsLabel = RegExp(
    r'^(?:ingredientes?|ingr)\.?\s*:\s*',
    caseSensitive: false,
  );
  // Rótulos bilíngues repetem a lista em inglês depois das declarações.
  static final RegExp _foreignLabel = RegExp(
    r'^ingredients\s*:',
    caseSensitive: false,
  );
  static final RegExp _declarationStart = RegExp(
    r'^(?:al[eé]rg[ií]cos?|cont[eé]m|podem? conter|tra[cç]os|'
    r'n[aã]o cont[eé]m|isent[oa]|sem gl[uú]ten)(?![\p{L}])',
    caseSensitive: false,
    unicode: true,
  );
  static final RegExp _allergensLabel = RegExp(
    r'^al[eé]rg[ií]cos?\s*:\s*',
    caseSensitive: false,
  );
  static final RegExp _hasLetter = RegExp(r'\p{L}', unicode: true);

  Future<IngredientsBreakdown> call(Product product) async {
    final mine = (await _profileRepository.getProfile())?.allergies ?? [];
    final myCodes = {for (final allergy in mine) allergy.code};
    final all = [
      ...mine,
      ...(await _profileRepository.getDefaultAllergies()).where(
        (allergy) => !myCodes.contains(allergy.code),
      ),
    ];
    final overall = {
      for (final alert in await _checkProduct.findAlerts(product, all))
        alert.allergy: alert,
    };

    final (:ingredients, :declaration) = _split(product.ingredientsText);
    final lines = [
      for (final item in ingredients)
        _line(
          item,
          await _checkProduct.findAlerts(
            Product(barcode: '', ingredientsText: item),
            all,
          ),
          overall,
          mine,
        ),
    ];
    return IngredientsBreakdown(
      ingredients: lines,
      declaration: declaration,
      declared: await _declared(product, declaration, mine, all),
    );
  }

  // O produto inteiro decide: com "zero lactose" no rótulo, o leite de um
  // ingrediente não conta para lactose, como na análise.
  IngredientLine _line(
    String item,
    List<AllergenAlert> alerts,
    Map<Allergy, AllergenAlert> overall,
    List<Allergy> mine,
  ) {
    IngredientLine? trace;
    IngredientLine? outside;
    for (final alert in alerts) {
      final whole = overall[alert.allergy];
      if (whole == null) continue;

      IngredientLine line(IngredientMark mark) => IngredientLine(
        name: item,
        mark: mark,
        allergy: alert.allergy,
        matchedTerm: alert.matchedTerms.first,
      );
      if (!mine.contains(alert.allergy)) {
        outside ??= line(IngredientMark.outsideProfile);
      } else if (whole.isTrace || alert.isTrace) {
        trace ??= line(IngredientMark.trace);
      } else {
        return line(IngredientMark.allergen);
      }
    }
    return trace ?? outside ?? IngredientLine(name: item);
  }

  Future<List<DeclaredAllergen>> _declared(
    Product product,
    String declaration,
    List<Allergy> mine,
    List<Allergy> all,
  ) async {
    final List<DeclaredAllergen> declared;
    if (product.allergenTags.isNotEmpty || product.traceTags.isNotEmpty) {
      final tags = await _allergenRepository.getAllergenTags();
      final names = await _allergenRepository.getAllergenTagNames();
      final myTags = {for (final allergy in mine) ...?tags[allergy.code]};
      DeclaredAllergen fromTag(String tag, {bool isTrace = false}) =>
          DeclaredAllergen(
            name: names[tag] ?? _tagName(tag),
            inProfile: myTags.contains(tag),
            isTrace: isTrace,
          );
      declared = [
        for (final tag in product.allergenTags) fromTag(tag),
        for (final tag in product.traceTags)
          if (!product.allergenTags.contains(tag)) fromTag(tag, isTrace: true),
      ];
    } else if (declaration.isNotEmpty) {
      final alerts = await _checkProduct.findAlerts(
        Product(barcode: '', ingredientsText: declaration),
        all,
      );
      declared = [
        for (final alert in alerts)
          DeclaredAllergen(
            name: alert.allergy.name,
            inProfile: mine.contains(alert.allergy),
            isTrace: alert.isTrace,
          ),
      ];
    } else {
      return const [];
    }
    int rank(DeclaredAllergen item) =>
        (item.inProfile ? 0 : 2) + (item.isTrace ? 1 : 0);
    return declared..sort((a, b) => rank(a) - rank(b));
  }

  static String _tagName(String tag) {
    final name = tag
        .replaceFirst(RegExp(r'^[a-z]{2}:'), '')
        .replaceAll('-', ' ');
    return name.isEmpty ? tag : _sentenceCase(name);
  }

  static ({List<String> ingredients, String declaration}) _split(String raw) {
    final text = raw.replaceAll('_', '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final ingredients = <String>[];
    final declaration = <String>[];

    for (final part in _topLevelSplit(text, '.;')) {
      final sentence = part.trim().replaceFirst(_ingredientsLabel, '');
      if (!_hasLetter.hasMatch(sentence)) continue;
      if (_foreignLabel.hasMatch(sentence)) break;
      if (declaration.isNotEmpty || _declarationStart.hasMatch(sentence)) {
        final clean = sentence.replaceFirst(_allergensLabel, '');
        if (_hasLetter.hasMatch(clean)) {
          declaration.add('${_sentenceCase(clean)}.');
        }
        continue;
      }
      final items = _topLevelSplit(sentence, ',');
      items.addAll(_splitLastAnd(items.removeLast()));
      ingredients.addAll([
        for (final item in items)
          if (_hasLetter.hasMatch(item)) _sentenceCase(item.trim()),
      ]);
    }
    return (ingredients: ingredients, declaration: declaration.join(' '));
  }

  /// "a, b e c": o último "e" separa ingredientes, menos em "farinha
  /// enriquecida com ferro e ácido fólico", que é um ingrediente só.
  static List<String> _splitLastAnd(String item) {
    final cut = _topLevelIndexes(item, ' e ').lastOrNull;
    if (cut == null || item.substring(0, cut).contains(' com ')) return [item];
    return [item.substring(0, cut), item.substring(cut + 3)];
  }

  /// Corta em [separators] fora de parênteses e colchetes, sem cortar
  /// números como "0.5".
  static List<String> _topLevelSplit(String text, String separators) {
    final parts = <String>[];
    var depth = 0;
    var start = 0;
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (char == '(' || char == '[') depth++;
      if ((char == ')' || char == ']') && depth > 0) depth--;
      if (depth > 0 || !separators.contains(char)) continue;
      final betweenDigits =
          i > 0 &&
          i < text.length - 1 &&
          _isDigit(text[i - 1]) &&
          _isDigit(text[i + 1]);
      if (betweenDigits) continue;
      parts.add(text.substring(start, i));
      start = i + 1;
    }
    parts.add(text.substring(start));
    return parts;
  }

  static List<int> _topLevelIndexes(String text, String pattern) {
    final indexes = <int>[];
    var depth = 0;
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (char == '(' || char == '[') depth++;
      if ((char == ')' || char == ']') && depth > 0) depth--;
      if (depth == 0 && text.startsWith(pattern, i)) indexes.add(i);
    }
    return indexes;
  }

  static bool _isDigit(String char) =>
      char.codeUnitAt(0) >= 48 && char.codeUnitAt(0) <= 57;

  /// Rótulo em caixa alta vira frase normal; o resto só ganha a maiúscula.
  static String _sentenceCase(String text) {
    final value = text.trim();
    if (value.isEmpty) return value;
    final shouting = value == value.toUpperCase();
    final body = shouting ? value.toLowerCase() : value;
    return body[0].toUpperCase() + body.substring(1);
  }
}
