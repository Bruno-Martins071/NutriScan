import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/text_normalizer.dart';
import '../../../product/domain/entities/product.dart';
import '../../domain/entities/allergen_check_result.dart';
import '../../domain/usecases/breakdown_ingredients.dart';
import '../widgets/allergen_tag.dart';
import '../widgets/result_appearance.dart';
import '../widgets/sub_page_header.dart';

/// "Ver ingredientes": cada ingrediente do rótulo com o que ele tem do perfil.
class IngredientsDetailPage extends StatefulWidget {
  const IngredientsDetailPage({
    super.key,
    required this.product,
    required this.status,
    required this.loadBreakdown,
  });

  final Product product;
  final AllergenCheckStatus status;
  final IngredientsBreakdownLoader loadBreakdown;

  @override
  State<IngredientsDetailPage> createState() => _IngredientsDetailPageState();
}

class _IngredientsDetailPageState extends State<IngredientsDetailPage> {
  static const double _maxContentWidth = 600;

  late final Future<IngredientsBreakdown> _breakdown = widget.loadBreakdown(
    widget.product,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            const SubPageHeader(title: 'Ingredientes'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ProductBanner(
                          product: widget.product,
                          status: widget.status,
                        ),
                        const SizedBox(height: 14),
                        const Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            AllergenTag(
                              'Contém alergênico seu',
                              kind: AllergenTagKind.allergen,
                            ),
                            AllergenTag('Traços', kind: AllergenTagKind.trace),
                            AllergenTag(
                              'Fora do seu perfil',
                              kind: AllergenTagKind.neutral,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        FutureBuilder(
                          future: _breakdown,
                          builder: (context, snapshot) => switch (snapshot) {
                            AsyncSnapshot(:final data?) => _Details(data),
                            AsyncSnapshot(hasError: true) => _Card(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                widget.product.ingredientsText.trim(),
                                style: AppTextStyles.lightBody,
                              ),
                            ),
                            _ => const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.brandStrong,
                                ),
                              ),
                            ),
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductBanner extends StatelessWidget {
  const _ProductBanner({required this.product, required this.status});

  final Product product;
  final AllergenCheckStatus status;

  String get _name {
    if (product.name.trim().isNotEmpty) return product.name.trim();
    return product.barcode.isEmpty
        ? 'Produto digitado'
        : 'Código ${product.barcode}';
  }

  String get _verdict => switch (status) {
    AllergenCheckStatus.containsAllergen => 'Contém alergênico do seu perfil',
    AllergenCheckStatus.traces => 'Pode conter traços do seu perfil',
    AllergenCheckStatus.safe => 'Nada do seu perfil',
    AllergenCheckStatus.unverified => 'Lista não confirmada',
    AllergenCheckStatus.insufficientData => 'Dados insuficientes',
    AllergenCheckStatus.noRestrictions => 'Perfil sem restrições',
  };

  @override
  Widget build(BuildContext context) {
    final appearance = ResultAppearance.of(status, productFound: true);
    final foreground = appearance.foreground;
    final subtitle = [
      product.brand.trim(),
      _verdict,
    ].where((part) => part.isNotEmpty).join(' · ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: appearance.background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: foreground.withValues(
                alpha: appearance.hasLightForeground ? 0.2 : 0.12,
              ),
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              appearance.iconAsset,
              width: 26,
              height: 26,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _name,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    height: 24 / 18,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontWeight: FontWeight.w400,
                    fontSize: 13,
                    height: 18 / 13,
                    color: foreground.withValues(alpha: 0.9),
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

class _Details extends StatelessWidget {
  const _Details(this.breakdown);

  final IngredientsBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final hasDeclaration =
        breakdown.declaration.isNotEmpty || breakdown.declared.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (breakdown.ingredients.isNotEmpty)
          _Card(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                for (final (index, line) in breakdown.ingredients.indexed)
                  _IngredientRow(line, showDivider: index > 0),
              ],
            ),
          ),
        if (hasDeclaration) ...[
          if (breakdown.ingredients.isNotEmpty) const SizedBox(height: 14),
          _DeclaredCard(breakdown),
        ],
      ],
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow(this.line, {required this.showDivider});

  final IngredientLine line;
  final bool showDivider;

  static const TextStyle _name = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 15,
    height: 20 / 15,
    color: AppColors.lightText,
  );

  /// "Lactose" quando o ingrediente começa pelo termo ("Leite em pó"); senão
  /// diz qual termo foi achado ("Lactose · contém leite").
  String? get _detail {
    final allergy = line.allergy;
    if (allergy == null) return null;
    return switch (line.mark) {
      IngredientMark.outsideProfile => '${allergy.name} · fora do seu perfil',
      IngredientMark.trace => '${allergy.name} · traços',
      _ =>
        _startsWithTerm
            ? allergy.name
            : '${allergy.name} · contém ${line.matchedTerm!.toLowerCase()}',
    };
  }

  bool get _startsWithTerm {
    final term = line.matchedTerm;
    if (term == null) return true;
    return TextNormalizer.normalize(line.name)
        .startsWith(TextNormalizer.normalize(term));
  }

  @override
  Widget build(BuildContext context) {
    final (markerColor, icon, legend) = switch (line.mark) {
      IngredientMark.clear => (
        AppColors.brandSoft,
        'assets/icons/ic_mark_check.svg',
        'Nada do seu perfil',
      ),
      IngredientMark.allergen => (
        AppColors.dangerSoft,
        'assets/icons/ic_mark_x.svg',
        'Contém alergênico seu',
      ),
      IngredientMark.trace => (
        AppColors.warningSoft,
        'assets/icons/ic_mark_bang.svg',
        'Traços',
      ),
      IngredientMark.outsideProfile => (
        AppColors.lightBackground,
        null,
        'Fora do seu perfil',
      ),
    };
    final nameStyle = switch (line.mark) {
      IngredientMark.allergen => _name.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.dangerStrong,
      ),
      IngredientMark.trace => _name.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.warningDeep,
      ),
      _ => _name,
    };
    final detail = _detail;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(top: BorderSide(color: AppColors.lightBorder))
            : null,
      ),
      child: MergeSemantics(
        child: Row(
          children: [
            Semantics(
              label: legend,
              child: Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: markerColor,
                  shape: BoxShape.circle,
                  border: icon == null
                      ? Border.all(color: AppColors.lightBorder)
                      : null,
                ),
                child: icon == null
                    ? null
                    : SvgPicture.asset(icon, width: 14, height: 14),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.name, style: nameStyle),
                  if (detail != null) ...[
                    const SizedBox(height: 1),
                    Text(detail, style: AppTextStyles.lightCaption),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeclaredCard extends StatelessWidget {
  const _DeclaredCard(this.breakdown);

  final IngredientsBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    return _Card(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Declarado pelo fabricante',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontWeight: FontWeight.w600,
              fontSize: 15,
              height: 20 / 15,
              color: AppColors.lightText,
            ),
          ),
          if (breakdown.declaration.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(breakdown.declaration, style: AppTextStyles.sectionSubtitle),
          ],
          if (breakdown.declared.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in breakdown.declared)
                  AllergenTag(
                    item.isTrace ? '${item.name} (traços)' : item.name,
                    kind: !item.inProfile
                        ? AllergenTagKind.neutral
                        : item.isTrace
                        ? AllergenTagKind.trace
                        : AllergenTagKind.allergen,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: child,
    );
  }
}
