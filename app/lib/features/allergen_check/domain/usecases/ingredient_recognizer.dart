import '../../../../core/utils/text_normalizer.dart';

/// Separa a lista do rótulo em ingredientes e diz quais o motor conhece.
///
/// O verde depende disso: um ingrediente desconhecido pode esconder um
/// alergênico, então impede o verde.
class IngredientRecognizer {
  IngredientRecognizer({
    required Iterable<String> known,
    required Iterable<String> allergenTerms,
    required Map<String, Set<String>> mayHide,
  }) : _known = {for (final name in known) TextNormalizer.normalize(name)},
       _allergenTerms = {
         for (final term in allergenTerms) TextNormalizer.normalize(term),
       },
       _mayHide = {
         for (final entry in mayHide.entries)
           TextNormalizer.normalize(entry.key): entry.value,
       };

  final Set<String> _known;
  final Set<String> _allergenTerms;
  final Map<String, Set<String>> _mayHide;

  static final RegExp _noise = RegExp(r'[_*]|\d+(?:[.,]\d+)?\s*%');
  // "INS322" e "INS 322" são o mesmo código.
  static final RegExp _insCode = RegExp(r'\bins ?(?=\d)');
  // Quantidades da tabela nutricional: "por 100 ml", "16mg".
  static final RegExp _amount = RegExp(
    r'^(?:por )?\d[\d ]*(?:mg|g|kg|ml|l|kcal)$',
  );
  // Ingrediente composto: o nome não diz tudo que vai dentro.
  static final RegExp _compound = RegExp(
    r'\b(?:molho|oleo|empanad[oa]s?|sabor|recheio|cobertura)\b',
  );
  static final RegExp _transgenic = RegExp(
    r' (?:geneticamente modificad[oa]s?|transgenic[oa]s?|nao transgenic[oa]s?)'
    r'(?: .+)?$',
  );
  static final RegExp _labels = RegExp(
    r'\b(?:ingredientes?|ingr|alergenicos?|alergicos?)\b\.?\s*:?',
  );
  // "mono e diglicerídeos" é um aditivo só; o "e" não separa ingredientes.
  static final RegExp _monoDi = RegExp(r'\bmono\s*(?:e|-)\s*di-?glicerideos');

  // Função do aditivo no rótulo: "emulsificante lecitina de soja".
  static const String _classes =
      r'(?:emulsificantes?|estabilizantes?|conservador(?:es)?|conservantes?|'
      r'acidulantes?|antioxidantes?(?: natura(?:l|is))?|'
      r'corantes?(?: natura(?:l|is)| artificia(?:l|is)| inorganicos?)?|'
      r'espessantes?|edulcorantes?(?: natura(?:l|is)| artificia(?:l|is))?|'
      r'regulador(?:es)? de acidez|realcador(?:es)? de sabor|antiumectantes?|'
      r'umectantes?|fermentos? quimicos?|melhorador(?:es)? de farinha|'
      r'sequestrantes?|gelificantes?|agentes? de (?:firmeza|massa|corpo)|'
      r'glaceantes?|antiespumantes?|antiaglutinantes?|vitaminas|'
      r'vitamina [a-z]\d{0,2}|minerais|sais minerais)';
  // "fermentos químicos: bicarbonato…" e "vitaminas (A, D…)": o nome da
  // função só apresenta a lista. Sozinho, sem dizer qual aditivo, bloqueia.
  static final RegExp _classHeader = RegExp('\\b$_classes\\s*[:(\\[]');
  static final RegExp _classPrefix = RegExp('^$_classes (?=.)');

  static final RegExp _separators = RegExp(
    r'[,|/+()\[\]{}:]|\be\b|\bou\b|\s+-\s+',
  );
  static final RegExp _leadingOf = RegExp(
    r'^(?:(?:de|do|da|dos|das) |(?:enriquecid[oa]s?|fortificad[oa]s?) com )',
  );
  // Frases do rótulo que não são ingredientes: "Alérgicos: contém leite e
  // derivados. Sem glúten.".
  static final RegExp _notIngredient = RegExp(
    r'^(?:(?:sem|zero|isento de|livre de) .+|derivados)$',
  );
  // Aroma não diz do que é feito e pode esconder qualquer alergênico.
  static final RegExp _aroma = RegExp(r'^aroma');
  static final RegExp _vitamin = RegExp(
    r'^(?:vitaminas? )?(?:a|c|d|d3|e|k|h|pp|b\d{1,2})$',
  );
  static final RegExp _enriched = RegExp(
    r' (?:enriquecid[oa]s?|fortificad[oa]s?)(?: com .+)?$',
  );
  static final RegExp _qualifiers = RegExp(
    r'(?: (?:novo|integra(?:l|is)|refinad[oa]s?|desnatad[oa]s?|'
    r'semidesnatad[oa]s?|em po|em flocos|em graos?|pasteurizad[oa]s?|'
    r'condensado|reconstituid[oa]s?|homogeneizado|uht|torrad[oa]s?|'
    r'moid[oa]s?|desidratad[oa]s?|cozid[oa]s?|fresc[oa]s?|liquid[oa]s?|'
    r'cristal|organic[oa]s?|iodado|potavel|polido|parboilizado|'
    r'hidrogenad[oa]s?|interesterificad[oa]s?|concentrad[oa]s?|'
    r'in natura|em cubos|em pedacos|triturad[oa]s?|ralad[oa]s?|'
    r'parcialmente desengordurad[oa]|alcalino|verdes?|branc[oa]s?|'
    r'zero lactose|sem lactose|deslactosado))+$',
  );
  // "creme de leite" é leite; "amido de milho" é milho.
  static final RegExp _forms = RegExp(
    r'^(?:farinha(?: integral)?|bebida|oleo(?: vegetal)?|amido|creme|soro|'
    r'doce|derivados?|clara|gema|'
    r'lecitina|proteina(?: isolada| concentrada| texturizada| hidrolisada)?|'
    r'gordura(?: vegetal)?|fecula|farelo|fibra|flocos|extrato|polpa|pure|'
    r'suco(?: concentrado)?|pasta|sementes?|graos?|xarope|oleina|estearina|'
    r'concentrado proteico|isolado proteico|permeado) de ',
  );

  List<String> entries(String text) {
    final clean = text
        .replaceAll(_noise, '')
        .replaceAll(_labels, '')
        .replaceAll(_insCode, 'ins ')
        .replaceAll(_monoDi, 'mono-diglicerideos')
        .replaceAll(_classHeader, ',');
    return [
      for (final part in clean.split(_separators))
        if (RegExp(r'[a-z]').hasMatch(part) &&
            !_notIngredient.hasMatch(part.trim()) &&
            !_amount.hasMatch(part.trim()) &&
            part.trim().length > 2)
          part.trim(),
    ];
  }

  Set<String>? hiddenAllergies(String entry) {
    var name = entry.trim().replaceFirst(_leadingOf, '');
    if (_aroma.hasMatch(name)) return null;

    var found = _lookup(name);
    if (found != null) return found;

    name = name.replaceFirst(_classPrefix, '').replaceFirst(_leadingOf, '');
    if (_aroma.hasMatch(name)) return null;
    // Um rótulo raramente empilha mais de três formas: "concentrado proteico
    // de soro de leite em pó".
    for (var i = 0; i < 4; i++) {
      found = _lookup(name) ?? _lookup(_withoutQualifiers(name));
      if (found != null) return found;
      final base = name.replaceFirst(_forms, '');
      if (base == name) break;
      name = base;
    }
    return null;
  }

  String _withoutQualifiers(String name) => name
      .replaceFirst(RegExp(r' ins \d+[a-z]*$'), '')
      .replaceFirst(_transgenic, '')
      .replaceFirst(_enriched, '')
      .replaceFirst(_qualifiers, '');

  bool _startsWithAllergen(String name) {
    if (_compound.hasMatch(name)) return false;
    return _allergenTerms.any(
      (term) => RegExp('^${RegExp.escape(term)}(?:s|es)?[ -]').hasMatch(name),
    );
  }

  Set<String>? _lookup(String name) {
    if (_vitamin.hasMatch(name)) return const {};
    final candidates = [
      name,
      if (name.endsWith('s')) name.substring(0, name.length - 1),
      if (name.endsWith('es')) name.substring(0, name.length - 2),
    ];
    for (final candidate in candidates) {
      final hidden = _mayHide[candidate];
      if (hidden != null) return hidden;
      if (_known.contains(candidate) || _allergenTerms.contains(candidate)) {
        return const {};
      }
    }
    return _startsWithAllergen(name) ? const {} : null;
  }
}
