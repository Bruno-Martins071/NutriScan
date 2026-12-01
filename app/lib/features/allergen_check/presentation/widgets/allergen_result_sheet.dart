import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../product/domain/entities/product.dart';
import '../../domain/entities/allergen_check_result.dart';
import '../../domain/usecases/check_barcode_allergens.dart';
import '../../domain/usecases/contribute_product_ingredients.dart';
import 'ingredients_form.dart';

class AllergenResultSheet extends StatefulWidget {
  const AllergenResultSheet({
    super.key,
    required this.barcode,
    required this.check,
    this.onSubmitIngredients,
  });

  final String barcode;
  final Future<BarcodeCheck> check;
  final IngredientsSubmission? onSubmitIngredients;

  @override
  State<AllergenResultSheet> createState() => _AllergenResultSheetState();
}

class _AllergenResultSheetState extends State<AllergenResultSheet> {
  late Future<BarcodeCheck> _check = widget.check;
  bool _isTypingIngredients = false;

  void _submitIngredients(
    Product? product,
    String name,
    String ingredientsText,
  ) {
    final submit = widget.onSubmitIngredients;
    if (submit == null) return;

    setState(() {
      _isTypingIngredients = false;
      _check = submit(
        barcode: widget.barcode,
        name: name,
        brand: product?.brand ?? '',
        ingredientsText: ingredientsText,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          32 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FutureBuilder(
          future: _check,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 120,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.brand),
                ),
              );
            }

            if (snapshot.hasError) {
              developer.log(
                'Falha ao checar o código ${widget.barcode}',
                name: 'AllergenResultSheet',
                error: snapshot.error,
                stackTrace: snapshot.stackTrace,
              );
            }

            final data = snapshot.data;
            final product = data?.product;
            final result =
                data?.result ??
                const AllergenCheckResult(
                  status: AllergenCheckStatus.insufficientData,
                );
            final productName = product == null || product.name.isEmpty
                ? 'Código ${widget.barcode}'
                : product.name;
            final canTypeIngredients =
                widget.onSubmitIngredients != null &&
                result.status == AllergenCheckStatus.insufficientData;

            if (_isTypingIngredients) {
              return IngredientsForm(
                initialName: product?.name ?? '',
                onSubmit: (name, ingredientsText) =>
                    _submitIngredients(product, name, ingredientsText),
                onCancel: () => setState(() => _isTypingIngredients = false),
              );
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _color(result.status),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _title(result.status),
                        style: AppTextStyles.instructionTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(productName, style: AppTextStyles.actionTitle),
                const SizedBox(height: 6),
                Text(
                  _description(result.status, found: product != null),
                  style: AppTextStyles.body,
                ),
                for (final alert in result.alerts) ...[
                  const SizedBox(height: 12),
                  Text(
                    alert.isTrace
                        ? '${alert.allergy.name} (traços)'
                        : alert.allergy.name,
                    style: AppTextStyles.actionTitle,
                  ),
                  Text(
                    alert.matchedTerms.join(', '),
                    style: AppTextStyles.body,
                  ),
                ],
                if (canTypeIngredients) ...[
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: 'Digitar ingredientes',
                    onPressed: () =>
                        setState(() => _isTypingIngredients = true),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Color _color(AllergenCheckStatus status) {
    return switch (status) {
      AllergenCheckStatus.safe => AppColors.brand,
      AllergenCheckStatus.containsAllergen => AppColors.danger,
      _ => AppColors.warning,
    };
  }

  String _title(AllergenCheckStatus status) {
    return switch (status) {
      AllergenCheckStatus.safe => 'Seguro para o seu perfil',
      AllergenCheckStatus.traces => 'Atenção: pode conter traços',
      AllergenCheckStatus.containsAllergen => 'Contém alérgeno',
      AllergenCheckStatus.insufficientData => 'Não foi possível confirmar',
      AllergenCheckStatus.noRestrictions => 'Nenhuma restrição cadastrada',
    };
  }

  String _description(AllergenCheckStatus status, {required bool found}) {
    return switch (status) {
      AllergenCheckStatus.safe =>
        'Nenhum ingrediente conflita com as suas restrições.',
      AllergenCheckStatus.traces => 'O rótulo indica possível presença de:',
      AllergenCheckStatus.containsAllergen =>
        'Ingredientes incompatíveis com as suas restrições:',
      AllergenCheckStatus.insufficientData =>
        found
            ? 'O produto não tem ingredientes cadastrados. '
                  'Digite os ingredientes do rótulo para analisar.'
            : 'Produto não encontrado. '
                  'Digite os ingredientes do rótulo para analisar.',
      AllergenCheckStatus.noRestrictions =>
        'Cadastre suas alergias no perfil para analisar o produto.',
    };
  }
}
