import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/allergen_check_result.dart';

class ResultAppearance {
  const ResultAppearance._({
    required this.background,
    required this.hasLightForeground,
    required this.iconAsset,
    required this.label,
    this.reasonTitle,
  });

  factory ResultAppearance.of(
    AllergenCheckStatus status, {
    required bool productFound,
    bool hasIngredients = false,
  }) {
    return switch (status) {
      AllergenCheckStatus.safe => const ResultAppearance._(
        background: AppColors.brandStrong,
        hasLightForeground: true,
        iconAsset: 'assets/icons/ic_result_safe.svg',
        label: 'SEGURO PARA VOCÊ',
        reasonTitle: 'Por que é verde',
      ),
      AllergenCheckStatus.containsAllergen => const ResultAppearance._(
        background: AppColors.dangerStrong,
        hasLightForeground: true,
        iconAsset: 'assets/icons/ic_result_danger.svg',
        label: 'CONTÉM ALERGÊNICO',
        reasonTitle: 'Por que é vermelho',
      ),
      AllergenCheckStatus.traces => const ResultAppearance._(
        background: AppColors.warning,
        hasLightForeground: false,
        iconAsset: 'assets/icons/ic_result_warning.svg',
        label: 'ATENÇÃO: PODE CONTER',
        reasonTitle: 'Por que é amarelo',
      ),
      AllergenCheckStatus.insufficientData => ResultAppearance._(
        background: AppColors.warning,
        hasLightForeground: false,
        iconAsset: 'assets/icons/ic_result_unknown.svg',
        label: switch ((productFound, hasIngredients)) {
          (false, _) => 'NÃO ESTÁ NA BASE',
          (true, false) => 'SEM INGREDIENTES NA BASE',
          (true, true) => 'NÃO DEU PARA CONFIRMAR',
        },
      ),
      AllergenCheckStatus.unverified => const ResultAppearance._(
        background: AppColors.warning,
        hasLightForeground: false,
        iconAsset: 'assets/icons/ic_result_unknown.svg',
        label: 'NÃO CONFIRMADO',
      ),
      AllergenCheckStatus.noRestrictions => const ResultAppearance._(
        background: AppColors.warning,
        hasLightForeground: false,
        iconAsset: 'assets/icons/ic_result_unknown.svg',
        label: 'PERFIL SEM RESTRIÇÕES',
      ),
    };
  }

  final Color background;
  final bool hasLightForeground;
  final String iconAsset;
  final String label;
  final String? reasonTitle;

  Color get foreground =>
      hasLightForeground ? AppColors.lightCard : AppColors.ink;

  Color get overlay =>
      foreground.withValues(alpha: hasLightForeground ? 0.18 : 0.12);

  String get backIconAsset => hasLightForeground
      ? 'assets/icons/ic_result_back_light.svg'
      : 'assets/icons/ic_result_back_dark.svg';

  SystemUiOverlayStyle get systemOverlayStyle => hasLightForeground
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark;
}
