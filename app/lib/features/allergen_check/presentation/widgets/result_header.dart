import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../profile/domain/entities/user_profile.dart';
import 'result_appearance.dart';

class ResultHeader extends StatelessWidget {
  const ResultHeader({
    super.key,
    required this.appearance,
    required this.profile,
    required this.onBack,
    this.readLabel = defaultReadLabel,
  });

  static const String defaultReadLabel = 'Lido agora';

  final ResultAppearance appearance;
  final UserProfile? profile;
  final VoidCallback onBack;

  /// Quando a leitura aconteceu, como "Lido agora" ou "Lido ontem às 09:41".
  final String readLabel;

  @override
  Widget build(BuildContext context) {
    final foreground = appearance.foreground;
    final allergies = profile?.allergies ?? const [];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Altura mínima, não fixa: cresce com a fonte do sistema (RNF08).
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Voltar',
                  child: Material(
                    color: appearance.overlay,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onBack,
                      child: SizedBox.square(
                        dimension: 44,
                        child: Center(
                          child: SvgPicture.asset(
                            appearance.backIconAsset,
                            width: 24,
                            height: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Resultado',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          height: 20 / 15,
                          color: foreground,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        readLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 12,
                          height: 16 / 12,
                          color: foreground.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                _ProfileChip(appearance: appearance, profile: profile),
              ],
            ),
          ),
        ),
        if (allergies.isNotEmpty) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                Text(
                  'Verificado para',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    height: 18 / 13,
                    color: foreground.withValues(alpha: 0.85),
                  ),
                ),
                for (final allergy in allergies)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: appearance.overlay,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      allergy.name,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        height: 16 / 12,
                        color: foreground,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ProfileChip extends StatelessWidget {
  const _ProfileChip({required this.appearance, required this.profile});

  final ResultAppearance appearance;
  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final foreground = appearance.foreground;
    final initial = profile?.initial ?? '';
    final name = profile?.name.trim() ?? '';

    return Container(
      constraints: const BoxConstraints(maxWidth: 140),
      padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
      decoration: BoxDecoration(
        color: appearance.overlay,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: foreground,
            ),
            child: initial.isEmpty
                ? Icon(
                    Icons.person_rounded,
                    size: 18,
                    color: appearance.background,
                  )
                : Text(
                    initial,
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      height: 18 / 14,
                      color: appearance.background,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              name.isEmpty ? 'Perfil' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                height: 20 / 14,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
