import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Cabeçalho claro das telas que saem do resultado: voltar e título.
class SubPageHeader extends StatelessWidget {
  const SubPageHeader({super.key, required this.title});

  final String title;

  static const TextStyle _title = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 22,
    height: 28 / 22,
    color: AppColors.lightText,
  );

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 20, 4),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              tooltip: 'Voltar',
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              padding: EdgeInsets.zero,
              icon: SvgPicture.asset(
                'assets/icons/ic_result_back_dark.svg',
                width: 24,
                height: 24,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(header: true, child: Text(title, style: _title)),
            ),
          ],
        ),
      ),
    );
  }
}
