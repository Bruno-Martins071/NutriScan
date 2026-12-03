import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/text_normalizer.dart';
import '../../../profile/domain/entities/allergy.dart';
import '../../domain/entities/allergen_alert.dart';
import '../../domain/entities/allergen_check_result.dart';

class ResultReasonsCard extends StatelessWidget {
  const ResultReasonsCard({
    super.key,
    required this.title,
    required this.result,
    required this.allergies,
    this.onShowIngredients,
  });

  final String title;
  final AllergenCheckResult result;
  final List<Allergy> allergies;
  final VoidCallback? onShowIngredients;

  static const String _tracesNotice =
      'Na dúvida, nunca verde. Você decide se o risco de traços é aceitável.';

  @override
  Widget build(BuildContext context) {
    final alerted = result.alerts.map((alert) => alert.allergy).toSet();
    final clear = allergies.where((allergy) => !alerted.contains(allergy));
    final contains = result.alerts.where((alert) => !alert.isTrace);
    final traces = result.alerts.where((alert) => alert.isTrace);
    final notice = _notice(contains);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    height: 22 / 16,
                    color: AppColors.lightText,
                  ),
                ),
                if (onShowIngredients != null)
                  GestureDetector(
                    onTap: onShowIngredients,
                    behavior: HitTestBehavior.opaque,
                    child: const Text(
                      'Ver ingredientes',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        height: 20 / 14,
                        color: AppColors.brandStrong,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (final alert in contains)
            _ReasonRow(
              name: alert.allergy.name,
              description: 'Contém: ${_terms(alert)}.',
              markerColor: AppColors.dangerSoft,
              markerAsset: 'assets/icons/ic_mark_x.svg',
            ),
          for (final alert in traces)
            _ReasonRow(
              name: alert.allergy.name,
              description:
                  'Pode conter traços. O rótulo cita: ${_terms(alert)}.',
              markerColor: AppColors.warningSoft,
              markerAsset: 'assets/icons/ic_mark_bang.svg',
            ),
          for (final allergy in clear)
            _ReasonRow(
              name: allergy.name,
              description: 'Não contém. Sem traços declarados.',
              markerColor: AppColors.brandSoft,
              markerAsset: 'assets/icons/ic_mark_check.svg',
            ),
          if (notice != null)
            _Notice(
              message: notice,
              background: AppColors.dangerSoft,
              textColor: AppColors.dangerDeep,
              iconAsset: 'assets/icons/ic_bang_danger.svg',
            )
          else if (result.status == AllergenCheckStatus.traces)
            const _Notice(
              message: _tracesNotice,
              background: AppColors.warningSoft,
              textColor: AppColors.warningInk,
              iconAsset: 'assets/icons/ic_bang_warning.svg',
            ),
        ],
      ),
    );
  }

  String _terms(AllergenAlert alert) =>
      alert.matchedTerms.map((term) => term.toLowerCase()).join(', ');

  String? _notice(Iterable<AllergenAlert> contains) {
    for (final alert in contains) {
      final name = TextNormalizer.normalize(alert.allergy.name);
      for (final term in alert.matchedTerms) {
        if (TextNormalizer.normalize(term) != name) {
          return '"$term" é ${alert.allergy.name.toLowerCase()} '
              'com outro nome no rótulo.';
        }
      }
    }
    return null;
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({
    required this.name,
    required this.description,
    required this.markerColor,
    required this.markerAsset,
  });

  final String name;
  final String description;
  final Color markerColor;
  final String markerAsset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: markerColor,
            ),
            child: SvgPicture.asset(markerAsset, width: 14, height: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    height: 20 / 14,
                    color: AppColors.lightText,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  description,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    height: 18 / 13,
                    color: AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.message,
    required this.background,
    required this.textColor,
    required this.iconAsset,
  });

  final String message;
  final Color background;
  final Color textColor;
  final String iconAsset;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SvgPicture.asset(iconAsset, width: 18, height: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontWeight: FontWeight.w500,
                fontSize: 13,
                height: 18 / 13,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
