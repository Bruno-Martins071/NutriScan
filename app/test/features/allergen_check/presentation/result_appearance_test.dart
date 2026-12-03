import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/core/theme/app_colors.dart';
import 'package:nutriscan/features/allergen_check/domain/entities/allergen_check_result.dart';
import 'package:nutriscan/features/allergen_check/presentation/widgets/result_appearance.dart';

void main() {
  ResultAppearance appearanceOf(
    AllergenCheckStatus status, {
    bool productFound = true,
    bool hasIngredients = false,
  }) => ResultAppearance.of(
    status,
    productFound: productFound,
    hasIngredients: hasIngredients,
  );

  group('cores e textos por status', () {
    test('verde usa fundo forte, texto claro e explica o verde', () {
      final appearance = appearanceOf(AllergenCheckStatus.safe);

      expect(appearance.background, AppColors.brandStrong);
      expect(appearance.hasLightForeground, isTrue);
      expect(appearance.iconAsset, 'assets/icons/ic_result_safe.svg');
      expect(appearance.label, 'SEGURO PARA VOCÊ');
      expect(appearance.reasonTitle, 'Por que é verde');
    });

    test('vermelho usa fundo de perigo e explica o vermelho', () {
      final appearance = appearanceOf(AllergenCheckStatus.containsAllergen);

      expect(appearance.background, AppColors.dangerStrong);
      expect(appearance.hasLightForeground, isTrue);
      expect(appearance.iconAsset, 'assets/icons/ic_result_danger.svg');
      expect(appearance.label, 'CONTÉM ALERGÊNICO');
      expect(appearance.reasonTitle, 'Por que é vermelho');
    });

    test('traços usa amarelo com texto escuro e explica o amarelo', () {
      final appearance = appearanceOf(AllergenCheckStatus.traces);

      expect(appearance.background, AppColors.warning);
      expect(appearance.hasLightForeground, isFalse);
      expect(appearance.iconAsset, 'assets/icons/ic_result_warning.svg');
      expect(appearance.label, 'ATENÇÃO: PODE CONTER');
      expect(appearance.reasonTitle, 'Por que é amarelo');
    });

    test(
      'sem dados diferencia produto ausente, sem lista e lista não reconhecida',
      () {
        final notFound = appearanceOf(
          AllergenCheckStatus.insufficientData,
          productFound: false,
        );
        final noIngredients = appearanceOf(
          AllergenCheckStatus.insufficientData,
        );
        final unrecognized = appearanceOf(
          AllergenCheckStatus.insufficientData,
          hasIngredients: true,
        );

        expect(notFound.label, 'NÃO ESTÁ NA BASE');
        expect(noIngredients.label, 'SEM INGREDIENTES NA BASE');
        expect(unrecognized.label, 'NÃO DEU PARA CONFIRMAR');
        for (final appearance in [notFound, noIngredients, unrecognized]) {
          expect(appearance.background, AppColors.warning);
          expect(appearance.iconAsset, 'assets/icons/ic_result_unknown.svg');
          expect(appearance.reasonTitle, isNull);
        }
      },
    );

    test('perfil sem restrições não tem card de motivos', () {
      final appearance = appearanceOf(
        AllergenCheckStatus.noRestrictions,
        productFound: false,
      );

      expect(appearance.background, AppColors.warning);
      expect(appearance.label, 'PERFIL SEM RESTRIÇÕES');
      expect(appearance.iconAsset, 'assets/icons/ic_result_unknown.svg');
      expect(appearance.reasonTitle, isNull);
    });

    test('nunca deixa um resultado sem dados parecer verde', () {
      for (final status in [
        AllergenCheckStatus.insufficientData,
        AllergenCheckStatus.noRestrictions,
        AllergenCheckStatus.traces,
      ]) {
        expect(appearanceOf(status).background, isNot(AppColors.brandStrong));
      }
    });
  });

  group('derivados do contraste', () {
    test('fundo escuro usa texto, voltar e status bar claros', () {
      final appearance = appearanceOf(AllergenCheckStatus.safe);

      expect(appearance.foreground, AppColors.lightCard);
      expect(appearance.overlay, AppColors.lightCard.withValues(alpha: 0.18));
      expect(appearance.backIconAsset, 'assets/icons/ic_result_back_light.svg');
      expect(appearance.systemOverlayStyle, SystemUiOverlayStyle.light);
    });

    test('fundo amarelo usa texto, voltar e status bar escuros', () {
      final appearance = appearanceOf(AllergenCheckStatus.traces);

      expect(appearance.foreground, AppColors.ink);
      expect(appearance.overlay, AppColors.ink.withValues(alpha: 0.12));
      expect(appearance.backIconAsset, 'assets/icons/ic_result_back_dark.svg');
      expect(appearance.systemOverlayStyle, SystemUiOverlayStyle.dark);
    });
  });

  test('todo status referencia ícones que existem nos assets', () async {
    TestWidgetsFlutterBinding.ensureInitialized();

    for (final status in AllergenCheckStatus.values) {
      final appearance = appearanceOf(status);
      for (final asset in [appearance.iconAsset, appearance.backIconAsset]) {
        await expectLater(
          rootBundle.load(asset),
          completes,
          reason: '$status → $asset',
        );
      }
    }
  });
}
