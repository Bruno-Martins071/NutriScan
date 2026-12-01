import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../product/domain/entities/product.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../domain/entities/allergen_check_result.dart';
import '../../domain/usecases/check_barcode_allergens.dart';
import '../../domain/usecases/contribute_product_ingredients.dart';
import '../widgets/ingredients_form.dart';
import '../widgets/result_appearance.dart';
import '../widgets/result_header.dart';
import '../widgets/result_help_card.dart';
import '../widgets/result_reasons_card.dart';

class AllergenResultPage extends StatefulWidget {
  const AllergenResultPage({
    super.key,
    required this.barcode,
    required this.checkBarcode,
    required this.profile,
    this.onSubmitIngredients,
  });

  final String barcode;
  final Future<BarcodeCheck> Function(String barcode) checkBarcode;
  final UserProfile? profile;
  final IngredientsSubmission? onSubmitIngredients;

  @override
  State<AllergenResultPage> createState() => _AllergenResultPageState();
}

class _AllergenResultPageState extends State<AllergenResultPage> {
  static const double _maxContentWidth = 600;
  static const String _notFoundMessage =
      'Não conseguimos analisar este produto. Sem dados, o NutriScan não '
      'marca verde. Digite os ingredientes do rótulo e a análise é feita na '
      'hora, sem internet.';
  static const String _noIngredientsMessage =
      'Este produto está sem a lista de ingredientes. Sem dados, o NutriScan '
      'não marca verde. Digite os ingredientes do rótulo e a análise é feita '
      'na hora, sem internet.';
  static const String _noRestrictionsMessage =
      'Seu perfil ainda não tem alergias ou intolerâncias. Cadastre as suas '
      'para o NutriScan analisar este produto.';

  late Future<BarcodeCheck> _check = _withFallback(
    Future.sync(() => widget.checkBarcode(widget.barcode)),
  );

  Future<BarcodeCheck> _withFallback(
    Future<BarcodeCheck> check, {
    Product? product,
  }) async {
    try {
      return await check;
    } catch (error, stackTrace) {
      developer.log(
        'Falha ao checar o código ${widget.barcode}',
        name: 'AllergenResultPage',
        error: error,
        stackTrace: stackTrace,
      );
      return (
        product: product,
        result: const AllergenCheckResult(
          status: AllergenCheckStatus.insufficientData,
        ),
      );
    }
  }

  Future<void> _typeIngredients(Product? product) async {
    final submit = widget.onSubmitIngredients;
    if (submit == null) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: IngredientsForm(
            initialName: product?.name ?? '',
            onCancel: () => Navigator.of(sheetContext).pop(),
            onSubmit: (name, ingredientsText) {
              Navigator.of(sheetContext).pop();
              setState(() {
                _check = _withFallback(
                  Future.sync(
                    () => submit(
                      barcode: widget.barcode,
                      name: name,
                      brand: product?.brand ?? '',
                      ingredientsText: ingredientsText,
                    ),
                  ),
                  product: product,
                );
              });
            },
          ),
        ),
      ),
    );
  }

  void _showIngredients(Product product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.lightCard,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ingredientes', style: AppTextStyles.sectionTitle),
              const SizedBox(height: 12),
              Text(
                product.ingredientsText.trim(),
                style: AppTextStyles.lightBody,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _check,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: AppColors.ink,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            ),
          );
        }

        final (:product, :result) = snapshot.requireData;
        final appearance = ResultAppearance.of(
          result.status,
          productFound: product != null,
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: appearance.systemOverlayStyle,
          child: Scaffold(
            backgroundColor: appearance.background,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                  child: Column(
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: IntrinsicHeight(
                                    child: _content(
                                      appearance,
                                      product,
                                      result,
                                    ),
                                  ),
                                ),
                              ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _ScanAgainButton(
                            appearance: appearance,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _content(
    ResultAppearance appearance,
    Product? product,
    AllergenCheckResult result,
  ) {
    final foreground = appearance.foreground;

    return Column(
      children: [
        const SizedBox(height: 8),
        ResultHeader(
          appearance: appearance,
          profile: widget.profile,
          onBack: () => Navigator.of(context).pop(),
        ),
        const SizedBox(height: 36),
        SvgPicture.asset(appearance.iconAsset, width: 120, height: 120),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Text(
                appearance.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  height: 18 / 14,
                  letterSpacing: 1.12,
                  color: foreground,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _title(product),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontWeight: FontWeight.w700,
                  fontSize: 32,
                  height: 38 / 32,
                  color: foreground,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _subtitle(product),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 15,
                  height: 22 / 15,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Spacer(flex: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _card(appearance, product, result),
        ),
        const SizedBox(height: 16),
        const Spacer(flex: 5),
      ],
    );
  }

  Widget _card(
    ResultAppearance appearance,
    Product? product,
    AllergenCheckResult result,
  ) {
    final reasonTitle = appearance.reasonTitle;
    if (reasonTitle != null) {
      final profile = widget.profile;
      return ResultReasonsCard(
        title: reasonTitle,
        result: result,
        allergies:
            profile?.allergies ??
            result.alerts.map((alert) => alert.allergy).toList(),
        checksTraces: profile?.warnAboutTraces ?? true,
        onShowIngredients:
            product == null || product.ingredientsText.trim().isEmpty
            ? null
            : () => _showIngredients(product),
      );
    }

    if (result.status == AllergenCheckStatus.noRestrictions) {
      return ResultHelpCard(
        message: _noRestrictionsMessage,
        actionLabel: 'Montar perfil',
        onAction: () => Navigator.of(context).pop(true),
      );
    }

    return ResultHelpCard(
      message: product == null ? _notFoundMessage : _noIngredientsMessage,
      actionLabel: 'Digitar ingredientes do rótulo',
      onAction: widget.onSubmitIngredients == null
          ? null
          : () => _typeIngredients(product),
    );
  }

  String _title(Product? product) {
    if (product == null) return 'Produto não encontrado';
    final name = product.name.trim();
    return name.isEmpty ? 'Produto sem nome' : name;
  }

  String _subtitle(Product? product) {
    final brand = product?.brand.trim() ?? '';
    return brand.isEmpty ? 'Código ${widget.barcode}' : brand;
  }
}

class _ScanAgainButton extends StatelessWidget {
  const _ScanAgainButton({required this.appearance, required this.onPressed});

  final ResultAppearance appearance;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isSecondary = appearance.reasonTitle == null;
    final background = isSecondary
        ? appearance.overlay
        : appearance.hasLightForeground
        ? AppColors.lightCard
        : AppColors.ink;
    final foreground = isSecondary
        ? appearance.foreground
        : appearance.hasLightForeground
        ? appearance.background
        : AppColors.lightCard;

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 17,
          height: 22 / 17,
        ),
      ),
      child: const Text('Ler outro produto'),
    );
  }
}
