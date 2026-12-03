// RNF08: cada tela em vários tamanhos de aparelho e com a fonte do sistema
// aumentada, sem overflow ("faixa amarela e preta") nem conteúdo cortado.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/core/theme/app_theme.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_alert.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/breakdown_ingredients.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import 'package:nutriscan/features/allergen_check/domain/usecases/find_typed_allergens.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/allergen_result_page.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/ingredients_detail_page.dart';
import 'package:nutriscan/features/allergen_check/presentation/pages/ingredients_entry_page.dart';
import 'package:nutriscan/features/history/presentation/pages/history_page.dart';
import 'package:nutriscan/features/home/presentation/pages/home_page.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';
import 'package:nutriscan/features/profile/domain/entities/allergy.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';
import 'package:nutriscan/features/profile/presentation/pages/profile_page.dart';
import 'package:nutriscan/features/profile/presentation/widgets/profile_identity_sheet.dart';

import '../features/history/presentation/fake_history_repository.dart';
import '../features/profile/fakes/fake_profile_repository.dart';

typedef _Screen = ({String name, Size size});

/// Tamanhos lógicos (dp) de aparelhos Android comuns.
const List<_Screen> _screens = [
  (name: 'entrada 320x568', size: Size(320, 568)),
  (name: 'comum 360x640', size: Size(360, 640)),
  (name: 'grande 412x915', size: Size(412, 915)),
  (name: 'tablet 800x1280', size: Size(800, 1280)),
  (name: 'deitado 640x360', size: Size(640, 360)),
  (name: 'deitado grande 915x412', size: Size(915, 412)),
];

/// Fonte do sistema: padrão, grande e a maior do Android.
const List<double> _textScales = [1.0, 1.3, 2.0];

final _profile = UserProfile(
  id: 1,
  name: 'Maria Aparecida dos Santos (mãe)',
  email: 'maria.aparecida@email.com',
  allergies: [
    ...fakeDefaultAllergies,
    const Allergy(name: 'Corante amarelo tartrazina', isCustom: true),
  ],
);

const _product = Product(
  barcode: '7891000100103',
  name: 'Biscoito Recheado Sabor Chocolate com Avelã Embalagem Família',
  brand: 'Marca Muito Conhecida do Brasil',
  ingredientsText: 'Farinha de trigo, açúcar, leite em pó, soja, amendoim.',
);

BarcodeCheck _check(AllergenCheckStatus status) => (
  product: status == AllergenCheckStatus.insufficientData ? null : _product,
  result: AllergenCheckResult(
    status: status,
    alerts: switch (status) {
      AllergenCheckStatus.containsAllergen => [
        AllergenAlert(
          allergy: fakeDefaultAllergies[0],
          matchedTerms: const ['Farinha de trigo', 'Malte', 'Cevada'],
        ),
        AllergenAlert(
          allergy: fakeDefaultAllergies[1],
          matchedTerms: const ['Leite em pó', 'Soro de leite'],
        ),
        AllergenAlert(
          allergy: fakeDefaultAllergies[4],
          matchedTerms: const ['Lecitina de soja'],
          isTrace: true,
        ),
      ],
      AllergenCheckStatus.traces => [
        AllergenAlert(
          allergy: fakeDefaultAllergies[3],
          matchedTerms: const ['Amendoim'],
          isTrace: true,
        ),
      ],
      _ => const [],
    },
  ),
);

Future<IngredientsSubmissionResult> _noSubmit({
  required String barcode,
  required String name,
  required String brand,
  required String ingredientsText,
}) async => _check(AllergenCheckStatus.safe);

typedef IngredientsSubmissionResult = BarcodeCheck;

Future<void> _pump(
  WidgetTester tester,
  _Screen screen,
  double textScale,
  Widget home,
) async {
  tester.view.physicalSize = screen.size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

void _forEachLayout(
  String screenName,
  Future<void> Function(WidgetTester tester, _Screen screen, double scale) body,
) {
  group(screenName, () {
    for (final screen in _screens) {
      for (final scale in _textScales) {
        testWidgets('${screen.name}, fonte ${scale}x', (tester) async {
          // Qualquer overflow vira falha do teste, com o widget responsável.
          await body(tester, screen, scale);
        });
      }
    }
  });
}

void main() {
  _forEachLayout('Câmera', (tester, screen, scale) async {
    await _pump(
      tester,
      screen,
      scale,
      HomePage(
        repository: FakeProfileRepository(profile: _profile),
        checkBarcode: (_) async => _check(AllergenCheckStatus.safe),
        submitIngredients: _noSubmit,
      ),
    );
  });

  for (final status in AllergenCheckStatus.values) {
    _forEachLayout('Resultado ${status.name}', (tester, screen, scale) async {
      await _pump(
        tester,
        screen,
        scale,
        AllergenResultPage(
          barcode: '7891000100103',
          checkBarcode: (_) async => _check(status),
          profile: _profile,
          onSubmitIngredients: _noSubmit,
        ),
      );
    });
  }

  _forEachLayout('Perfil', (tester, screen, scale) async {
    await _pump(
      tester,
      screen,
      scale,
      ProfilePage(repository: FakeProfileRepository(profile: _profile)),
    );
  });

  _forEachLayout('Histórico', (tester, screen, scale) async {
    await _pump(
      tester,
      screen,
      scale,
      HistoryPage(
        repository: FakeHistoryRepository(),
        clock: () => testNow,
        checkBarcode: (_) async => _check(AllergenCheckStatus.safe),
      ),
    );
  });

  _forEachLayout('Ver ingredientes', (tester, screen, scale) async {
    const lactose = Allergy(code: 'lactose', name: 'Lactose');
    await _pump(
      tester,
      screen,
      scale,
      IngredientsDetailPage(
        product: const Product(
          barcode: '7891000100103',
          name: 'Chocolate ao Leite com Amendoim e Castanhas',
          brand: 'Lacta',
          ingredientsText: 'Açúcar, leite em pó integral.',
        ),
        status: AllergenCheckStatus.containsAllergen,
        loadBreakdown: (_) async => const IngredientsBreakdown(
          ingredients: [
            IngredientLine(name: 'Açúcar'),
            IngredientLine(
              name: 'Soro de leite em pó desmineralizado e concentrado',
              mark: IngredientMark.allergen,
              allergy: lactose,
              matchedTerm: 'Leite',
            ),
            IngredientLine(
              name: 'Emulsificante lecitina de soja',
              mark: IngredientMark.outsideProfile,
              allergy: Allergy(code: 'soy', name: 'Soja'),
              matchedTerm: 'Soja',
            ),
          ],
          declaration: 'Contém leite e soja. Pode conter amendoim e trigo.',
          declared: [
            DeclaredAllergen(name: 'Leite', inProfile: true),
            DeclaredAllergen(name: 'Glúten', inProfile: true, isTrace: true),
            DeclaredAllergen(name: 'Amendoim', inProfile: false, isTrace: true),
          ],
        ),
      ),
    );
    await tester.pump();
  });

  _forEachLayout('Digitar ingredientes', (tester, screen, scale) async {
    await _pump(
      tester,
      screen,
      scale,
      IngredientsEntryPage(
        initialName: 'Biscoito recheado de chocolate',
        findAllergens: (_) async => const [
          TypedAllergen(
            allergy: Allergy(code: 'gluten', name: 'Glúten'),
            excerpt: 'farinha de trigo',
            inProfile: true,
          ),
          TypedAllergen(
            allergy: Allergy(code: 'lactose', name: 'Lactose'),
            excerpt: 'soro de leite',
            inProfile: true,
          ),
          TypedAllergen(
            allergy: Allergy(code: 'egg', name: 'Ovo'),
            excerpt: 'ovo',
            inProfile: true,
            isTrace: true,
          ),
          TypedAllergen(
            allergy: Allergy(code: 'milk_protein', name: 'Leite (proteína)'),
            excerpt: 'soro de leite',
            inProfile: false,
          ),
        ],
      ),
    );
    await tester.tap(find.text('Analisar ingredientes'));
    await tester.pump();
    await tester.enterText(
      find.byKey(IngredientsEntryPage.ingredientsFieldKey),
      'Farinha de trigo enriquecida com ferro e ácido fólico, açúcar, '
      'gordura vegetal, soro de leite em pó, cacau em pó, amido, sal, '
      'emulsificante lecitina de soja, fermentos químicos, aromatizante.',
    );
    await tester.pump(const Duration(milliseconds: 300));
  });

  _forEachLayout('Painel de nome do perfil', (tester, screen, scale) async {
    await _pump(
      tester,
      screen,
      scale,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showProfileIdentitySheet(
                context,
                name: _profile.name,
                email: _profile.email,
                avatarColorIndex: 1,
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  });
}
