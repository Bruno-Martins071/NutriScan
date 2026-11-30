import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../product/domain/entities/product.dart';
import '../../domain/entities/allergen_check_result.dart';

class AllergenResultSheet extends StatelessWidget {
  const AllergenResultSheet({
    super.key,
    required this.barcode,
    required this.check,
  });

  final String barcode;
  final Future<({Product? product, AllergenCheckResult result})> check;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: FutureBuilder(
          future: check,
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
                'Falha ao checar o código $barcode',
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
                ? 'Código $barcode'
                : product.name;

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
