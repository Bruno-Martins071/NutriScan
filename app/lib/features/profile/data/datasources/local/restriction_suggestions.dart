import '../../../domain/entities/restriction_suggestion.dart';

const List<RestrictionSuggestion> restrictionSuggestions = [
  // "Leite" vai para a proteína do leite, que cobre também tudo o que a
  // lactose cobre; é o lado seguro para quem não disse qual dos dois é.
  RestrictionSuggestion(
    name: 'Leite (proteína)',
    allergyCode: 'milk_protein',
    aliases: [
      'Leite',
      'Leite de vaca',
      'Proteína do leite',
      'Alergia ao leite',
      'APLV',
      'Caseína',
      'Laticínios',
      'Derivados de leite',
    ],
  ),
  RestrictionSuggestion(
    name: 'Lactose',
    allergyCode: 'lactose',
    aliases: ['Intolerância à lactose'],
  ),
  RestrictionSuggestion(
    name: 'Glúten',
    allergyCode: 'gluten',
    aliases: ['Doença celíaca', 'Celíaco', 'Celíaca'],
  ),
  RestrictionSuggestion(name: 'Ovo', allergyCode: 'egg', aliases: ['Ovos']),
  RestrictionSuggestion(
    name: 'Amendoim',
    allergyCode: 'peanut',
    aliases: ['Amendoins'],
  ),
  RestrictionSuggestion(
    name: 'Castanhas',
    allergyCode: 'tree_nuts',
    aliases: ['Castanha', 'Nozes', 'Oleaginosas'],
  ),
  RestrictionSuggestion(
    name: 'Frutos do mar',
    allergyCode: 'shellfish',
    aliases: ['Crustáceos', 'Camarão'],
  ),
  RestrictionSuggestion(
    name: 'Peixe',
    allergyCode: 'fish',
    aliases: ['Peixes'],
  ),
  RestrictionSuggestion(
    name: 'Gergelim',
    allergyCode: 'sesame',
    aliases: ['Sésamo'],
  ),
  RestrictionSuggestion(
    name: 'Corante amarelo',
    aliases: ['Tartrazina', 'Amarelo tartrazina', 'INS 102', 'E102'],
  ),
  RestrictionSuggestion(
    name: 'Corante vermelho',
    aliases: ['Vermelho 40', 'Vermelho allura', 'INS 129', 'E129'],
  ),
  RestrictionSuggestion(
    name: 'Glutamato monossódico',
    aliases: ['Realçador de sabor', 'INS 621', 'E621'],
  ),
  RestrictionSuggestion(
    name: 'Aspartame',
    aliases: ['Adoçante', 'INS 951', 'E951'],
  ),
  RestrictionSuggestion(
    name: 'Fenilalanina',
    aliases: ['Fenilcetonúria', 'PKU'],
  ),
  RestrictionSuggestion(name: 'Milho', aliases: ['Amido de milho', 'Fubá']),
  RestrictionSuggestion(name: 'Mostarda'),
  RestrictionSuggestion(name: 'Aipo', aliases: ['Salsão']),
  RestrictionSuggestion(name: 'Tremoço'),
  RestrictionSuggestion(
    name: 'Moluscos',
    aliases: ['Lula', 'Polvo', 'Mexilhão'],
  ),
  RestrictionSuggestion(name: 'Cacau', aliases: ['Chocolate']),
  RestrictionSuggestion(name: 'Frutose', aliases: ['Intolerância à frutose']),
];
