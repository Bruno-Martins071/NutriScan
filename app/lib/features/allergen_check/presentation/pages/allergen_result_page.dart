import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../product/domain/entities/product.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../domain/entities/allergen_check_result.dart';
import '../../domain/usecases/breakdown_ingredients.dart';
import '../../domain/usecases/check_barcode_allergens.dart';
import '../../domain/usecases/contribute_product_ingredients.dart';
import '../../domain/usecases/find_typed_allergens.dart';
import 'ingredients_detail_page.dart';
import 'ingredients_entry_page.dart';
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
    this.findTypedAllergens,
    this.breakdownIngredients,
    this.readLabel = ResultHeader.defaultReadLabel,
    this.closeLabel = defaultCloseLabel,
  });

  static const String defaultCloseLabel = 'Ler outro produto';

  final String barcode;
  final Future<BarcodeCheck> Function(String barcode) checkBarcode;
  final UserProfile? profile;
  final IngredientsSubmission? onSubmitIngredients;
  final TypedAllergensFinder? findTypedAllergens;
  final IngredientsBreakdownLoader? breakdownIngredients;

  /// Textos que mudam quando o resultado é reaberto pelo histórico.
  final String readLabel;
  final String closeLabel;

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
  static const String _unverifiedMessage =
      'Não achamos nada das suas restrições, mas esta lista de ingredientes '
      'foi enviada por outra pessoa e não foi conferida. Na dúvida, o '
      'NutriScan não marca verde. Confira o rótulo ou digite os ingredientes '
      'dele para analisar.';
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
    final result = await _orInsufficientData(check, product: product);
    // RNF04: vibração leve quando o semáforo aparece, junto com cor, ícone e
    // texto. Só funciona com a vibração ao toque ativada no aparelho.
    unawaited(HapticFeedback.lightImpact());
    return result;
  }

  Future<BarcodeCheck> _orInsufficientData(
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

    final typed = await IngredientsEntryPage.open(
      context,
      initialName: product?.name ?? '',
      initialIngredients: product?.source == ProductSource.typedByUser
          ? product!.ingredientsText
          : '',
      shares: widget.barcode.isNotEmpty,
      findAllergens: widget.findTypedAllergens,
    );
    if (typed == null || !mounted) return;
    setState(() {
      _check = _withFallback(
        Future.sync(
          () => submit(
            barcode: widget.barcode,
            name: typed.name,
            brand: product?.brand ?? '',
            ingredientsText: typed.ingredientsText,
          ),
        ),
        product: product,
      );
    });
  }

  void _showIngredients(
    Product product,
    AllergenCheckStatus status,
    IngredientsBreakdownLoader loadBreakdown,
  ) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => IngredientsDetailPage(
          product: product,
          status: status,
          loadBreakdown: loadBreakdown,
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
          hasIngredients: _hasIngredients(product),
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
                            label: widget.closeLabel,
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
          readLabel: widget.readLabel,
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
        onShowIngredients: switch (widget.breakdownIngredients) {
          final load?
              when product != null &&
                  product.ingredientsText.trim().isNotEmpty =>
            () => _showIngredients(product, result.status, load),
          _ => null,
        },
      );
    }

    if (result.status == AllergenCheckStatus.noRestrictions) {
      return ResultHelpCard(
        message: _noRestrictionsMessage,
        actionLabel: 'Montar perfil',
        onAction: () => Navigator.of(context).pop(true),
      );
    }

    final message = switch (result.status) {
      AllergenCheckStatus.unverified => _unverifiedMessage,
      _ when product == null => _notFoundMessage,
      _ when !_hasIngredients(product) => _noIngredientsMessage,
      _ => _unrecognizedMessage(result),
    };
    final typed = product?.source == ProductSource.typedByUser;
    return ResultHelpCard(
      message: message,
      actionLabel: typed
          ? 'Revisar ingredientes'
          : 'Digitar ingredientes do rótulo',
      onAction: widget.onSubmitIngredients == null
          ? null
          : () => _typeIngredients(product),
    );
  }

  static bool _hasIngredients(Product? product) =>
      product != null && product.ingredientsText.trim().isNotEmpty;

  /// Há lista, mas o motor não conhece tudo o que está nela.
  static String _unrecognizedMessage(AllergenCheckResult result) {
    const noGreen =
        'Sem conhecer todos os ingredientes, o NutriScan não marca verde: um '
        'deles pode esconder um alergênico.';
    final names = result.unrecognized;
    if (names.isEmpty) {
      return result.incomplete
          ? 'A lista parece incompleta. Sem ela inteira, o NutriScan não marca '
                'verde. Confira o rótulo e digite todos os ingredientes.'
          : 'Não conseguimos ler esta lista de ingredientes. $noGreen Confira '
                'o rótulo e digite a lista de novo.';
    }
    const shown = 3;
    final quoted = [for (final name in names.take(shown)) '"$name"'];
    final rest = names.length - shown;
    final list = rest > 0
        ? '${quoted.join(', ')} e mais $rest'
        : quoted.length == 1
        ? quoted.single
        : '${quoted.sublist(0, quoted.length - 1).join(', ')} e ${quoted.last}';
    return 'Não reconhecemos $list. $noGreen Confira o rótulo e escreva o '
        'nome de cada ingrediente como está nele.';
  }

  String _title(Product? product) {
    if (product == null) return 'Produto não encontrado';
    final name = product.name.trim();
    return name.isEmpty ? 'Produto sem nome' : name;
  }

  String _subtitle(Product? product) {
    final brand = product?.brand.trim() ?? '';
    if (brand.isNotEmpty) return brand;
    return widget.barcode.isEmpty
        ? 'Ingredientes digitados'
        : 'Código ${widget.barcode}';
  }
}

class _ScanAgainButton extends StatelessWidget {
  const _ScanAgainButton({
    required this.appearance,
    required this.label,
    required this.onPressed,
  });

  final ResultAppearance appearance;
  final String label;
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
      child: Text(label),
    );
  }
}
