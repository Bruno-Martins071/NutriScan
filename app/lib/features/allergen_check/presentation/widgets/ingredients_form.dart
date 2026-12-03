import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

class IngredientsForm extends StatefulWidget {
  const IngredientsForm({
    super.key,
    required this.onSubmit,
    required this.onCancel,
    this.initialName = '',
  });

  final String initialName;
  final void Function(String name, String ingredientsText) onSubmit;
  final VoidCallback onCancel;

  @override
  State<IngredientsForm> createState() => _IngredientsFormState();
}

class _IngredientsFormState extends State<IngredientsForm> {
  static const String _emptyIngredientsMessage =
      'Digite os ingredientes do rótulo antes de analisar.';
  static final RegExp _hasWord = RegExp(r'\p{L}{3,}', unicode: true);

  late final TextEditingController _nameController = TextEditingController(
    text: widget.initialName,
  );
  final TextEditingController _ingredientsController = TextEditingController();
  String? _ingredientsError;

  @override
  void dispose() {
    _nameController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  void _submit() {
    final ingredients = _ingredientsController.text.trim();
    if (!_hasWord.hasMatch(ingredients)) {
      setState(() => _ingredientsError = _emptyIngredientsMessage);
      return;
    }
    widget.onSubmit(_nameController.text.trim(), ingredients);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Digite os ingredientes',
          style: AppTextStyles.instructionTitle,
        ),
        const SizedBox(height: 6),
        const Text(
          'Copie a lista do rótulo. Ela fica salva e é compartilhada com '
          'outras pessoas que lerem este produto.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nameController,
          maxLength: 80,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          style: AppTextStyles.actionTitle,
          decoration: _decoration('Nome do produto (opcional)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ingredientsController,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          style: AppTextStyles.actionTitle,
          onChanged: (_) {
            if (_ingredientsError != null) {
              setState(() => _ingredientsError = null);
            }
          },
          decoration: _decoration('Ingredientes', errorText: _ingredientsError),
        ),
        const SizedBox(height: 16),
        PrimaryButton(label: 'Analisar e compartilhar', onPressed: _submit),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: widget.onCancel,
            child: const Text(
              'Cancelar',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _decoration(String label, {String? errorText}) {
    return InputDecoration(
      labelText: label,
      errorText: errorText,
      counterText: '',
      alignLabelWithHint: true,
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      floatingLabelStyle: const TextStyle(color: AppColors.brand),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: AppColors.glassBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppColors.brand, width: 2),
      ),
    );
  }
}
