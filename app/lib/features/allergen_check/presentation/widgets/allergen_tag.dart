import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

enum AllergenTagKind { allergen, trace, neutral }

/// Etiqueta vermelha (do perfil), amarela (traços) ou cinza (fora do perfil).
class AllergenTag extends StatelessWidget {
  const AllergenTag(this.label, {super.key, required this.kind});

  final String label;
  final AllergenTagKind kind;

  @override
  Widget build(BuildContext context) {
    final (background, color, icon) = switch (kind) {
      AllergenTagKind.allergen => (
        AppColors.dangerSoft,
        AppColors.dangerStrong,
        'assets/icons/ic_mark_x.svg',
      ),
      AllergenTagKind.trace => (
        AppColors.warningSoft,
        AppColors.warningDeep,
        'assets/icons/ic_mark_bang.svg',
      ),
      AllergenTagKind.neutral => (
        AppColors.lightBackground,
        AppColors.lightTextSecondary,
        null,
      ),
    };

    return Container(
      padding: EdgeInsets.fromLTRB(icon == null ? 10 : 8, 5, 10, 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            SvgPicture.asset(icon, width: 14, height: 14),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                height: 16 / 12,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
