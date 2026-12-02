import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/section_card.dart';

class ManualIngredientsPage extends StatelessWidget {
  const ManualIngredientsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.lightBorder),
    );
    return Theme(
      data: AppTheme.light.copyWith(
        inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: AppColors.lightBackground,
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(
              color: AppColors.brandStrong,
              width: 2,
            ),
          ),
        ),
      ),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  const SliverToBoxAdapter(
                    child: PageHeader(title: 'Digitar ingredientes'),
                  ),
                  const SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Copie a lista de ingredientes do rótulo.',
                            style: AppTextStyles.sectionSubtitle,
                          ),
                          SizedBox(height: 16),
                          SectionCard(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              children: [
                                TextField(
                                  textInputAction: TextInputAction.next,
                                  decoration: InputDecoration(
                                    labelText: 'Nome do produto (opcional)',
                                  ),
                                ),
                                SizedBox(height: 12),
                                TextField(
                                  minLines: 4,
                                  maxLines: 7,
                                  maxLength: 1000,
                                  maxLengthEnforcement:
                                      MaxLengthEnforcement.enforced,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: InputDecoration(
                                    labelText: 'Ingredientes',
                                    alignLabelWithHint: true,
                                    helperText: 'Separe por vírgula',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 12),
                          SectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Encontrado enquanto você digita',
                                  style: AppTextStyles.sectionTitle,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'A identificação de alergênicos ainda está indisponível.',
                                  style: AppTextStyles.sectionSubtitle,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Confira se digitou a lista inteira: um ingrediente esquecido muda o resultado.',
                            style: AppTextStyles.sectionSubtitle,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(20, 24, 20, 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          PrimaryButton(label: 'Analisar ingredientes'),
                          SizedBox(height: 8),
                          Text(
                            'Análise no aparelho · sem envio à base',
                            style: AppTextStyles.lightCaption,
                          ),
                        ],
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
  }
}
