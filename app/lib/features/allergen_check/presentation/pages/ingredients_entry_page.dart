import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../domain/usecases/find_typed_allergens.dart';
import '../widgets/allergen_tag.dart';
import '../widgets/sub_page_header.dart';

typedef TypedIngredients = ({String name, String ingredientsText});

/// Tela "Digitar ingredientes": devolve o que a pessoa digitou ao fechar.
class IngredientsEntryPage extends StatefulWidget {
  const IngredientsEntryPage({
    super.key,
    this.initialName = '',
    this.initialIngredients = '',
    this.shares = false,
    this.findAllergens,
  });

  static const Key nameFieldKey = ValueKey('ingredients-entry-name');
  static const Key ingredientsFieldKey = ValueKey('ingredients-entry-text');

  final String initialName;

  /// Lista já digitada, para revisar depois de um resultado amarelo.
  final String initialIngredients;

  /// Com o código de barras conhecido, a lista fica salva e é compartilhada.
  final bool shares;
  final TypedAllergensFinder? findAllergens;

  static Future<TypedIngredients?> open(
    BuildContext context, {
    String initialName = '',
    String initialIngredients = '',
    bool shares = false,
    TypedAllergensFinder? findAllergens,
  }) {
    return Navigator.of(context).push<TypedIngredients>(
      MaterialPageRoute(
        builder: (_) => IngredientsEntryPage(
          initialName: initialName,
          initialIngredients: initialIngredients,
          shares: shares,
          findAllergens: findAllergens,
        ),
      ),
    );
  }

  @override
  State<IngredientsEntryPage> createState() => _IngredientsEntryPageState();
}

class _IngredientsEntryPageState extends State<IngredientsEntryPage> {
  static const int maxLength = 2000;
  static const double _maxContentWidth = 600;
  static const Duration _findDelay = Duration(milliseconds: 250);
  static const String _emptyIngredientsMessage =
      'Digite os ingredientes do rótulo antes de analisar.';
  static final RegExp _hasWord = RegExp(r'\p{L}{3,}', unicode: true);

  late final TextEditingController _nameController = TextEditingController(
    text: widget.initialName,
  );
  late final TextEditingController _ingredientsController =
      TextEditingController(text: widget.initialIngredients);
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _ingredientsFocus = FocusNode();

  String? _error;
  List<TypedAllergen> _found = const [];
  Timer? _findTimer;
  int _findRequest = 0;

  bool get _hasIngredients => _hasWord.hasMatch(_ingredientsController.text);

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(_refresh);
    _ingredientsFocus.addListener(_refresh);
    if (_hasIngredients) _scheduleFind(_ingredientsController.text);
  }

  @override
  void dispose() {
    _findTimer?.cancel();
    _nameController.dispose();
    _ingredientsController.dispose();
    _nameFocus.dispose();
    _ingredientsFocus.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _onIngredientsChanged(String text) {
    setState(() => _error = null);
    _scheduleFind(text);
  }

  void _scheduleFind(String text) {
    final find = widget.findAllergens;
    if (find == null) return;

    _findTimer?.cancel();
    final request = ++_findRequest;
    _findTimer = Timer(_findDelay, () async {
      final found = _hasIngredients ? await find(text) : <TypedAllergen>[];
      if (!mounted || request != _findRequest) return;
      setState(() => _found = found);
    });
  }

  void _submit() {
    if (!_hasIngredients) {
      setState(() => _error = _emptyIngredientsMessage);
      _ingredientsFocus.requestFocus();
      return;
    }
    Navigator.of(context).pop<TypedIngredients>((
      name: _nameController.text.trim(),
      ingredientsText: _ingredientsController.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            const SubPageHeader(title: 'Digitar ingredientes'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: _centered(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Copie a lista de ingredientes do rótulo. A análise é '
                        'feita no aparelho, sem internet.',
                        style: AppTextStyles.sectionSubtitle,
                      ),
                      const SizedBox(height: 14),
                      _card(
                        Column(
                          children: [
                            _FieldBox(
                              label: 'Nome do produto (opcional)',
                              labelGap: 2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              focused: _nameFocus.hasFocus,
                              child: TextField(
                                key: IngredientsEntryPage.nameFieldKey,
                                controller: _nameController,
                                focusNode: _nameFocus,
                                maxLength: 80,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                onSubmitted: (_) =>
                                    _ingredientsFocus.requestFocus(),
                                style: _Styles.name,
                                decoration: _Styles.bare,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _ingredientsField(),
                          ],
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        _ErrorMessage(_error!),
                      ],
                      if (widget.findAllergens != null && _hasIngredients) ...[
                        const SizedBox(height: 14),
                        _card(_FoundAllergens(_found)),
                      ],
                      const SizedBox(height: 14),
                      const Text(
                        'Confira se digitou a lista inteira: um ingrediente '
                        'esquecido muda o resultado.',
                        style: _Styles.hint,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _footer(),
          ],
        ),
      ),
    );
  }

  Widget _ingredientsField() {
    return _FieldBox(
      label: 'Ingredientes',
      labelGap: 6,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      focused: _ingredientsFocus.hasFocus,
      hasError: _error != null,
      footer: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            const Text('Separe por vírgula', style: AppTextStyles.lightCaption),
            Text(
              '${_ingredientsController.text.length} / $maxLength',
              style: AppTextStyles.lightCaption,
            ),
          ],
        ),
      ),
      child: TextField(
        key: IngredientsEntryPage.ingredientsFieldKey,
        controller: _ingredientsController,
        focusNode: _ingredientsFocus,
        autofocus: true,
        minLines: 4,
        maxLines: 8,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
        onChanged: _onIngredientsChanged,
        style: _Styles.ingredients,
        decoration: _Styles.bare,
      ),
    );
  }

  Widget _footer() {
    return ColoredBox(
      color: AppColors.lightBackground.withValues(alpha: 0.96),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
        child: _centered(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(label: 'Analisar ingredientes', onPressed: _submit),
              const SizedBox(height: 8),
              Text(
                widget.shares
                    ? 'Analisado no aparelho · compartilhado com quem ler '
                          'este produto'
                    : 'Analisado no aparelho · não vai para a base',
                textAlign: TextAlign.center,
                style: AppTextStyles.lightCaption,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _centered(Widget child) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: child,
      ),
    );
  }

  static Widget _card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lightCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: child,
    );
  }
}

abstract final class _Styles {
  static const InputDecoration bare = InputDecoration(
    isCollapsed: true,
    border: InputBorder.none,
    counterText: '',
  );

  static const TextStyle name = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16,
    height: 22 / 16,
    color: AppColors.lightText,
  );

  static const TextStyle ingredients = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16,
    height: 24 / 16,
    color: AppColors.lightText,
  );

  static const TextStyle cardTitle = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 15,
    height: 20 / 15,
    color: AppColors.lightText,
  );

  static const TextStyle hint = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 13,
    height: 18 / 13,
    color: AppColors.lightTextSecondary,
  );
}

class _FieldBox extends StatelessWidget {
  const _FieldBox({
    required this.label,
    required this.labelGap,
    required this.padding,
    required this.focused,
    required this.child,
    this.hasError = false,
    this.footer,
  });

  final String label;
  final double labelGap;
  final EdgeInsets padding;
  final bool focused;
  final bool hasError;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final accent = hasError
        ? AppColors.dangerStrong
        : focused
        ? AppColors.brandStrong
        : null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: hasError
            ? AppColors.dangerSoft
            : focused
            ? AppColors.lightCard
            : AppColors.lightBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent ?? AppColors.lightBorder,
          width: accent == null ? 1 : 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // O rótulo fica fora do TextField: junta os dois para o leitor de
          // tela anunciar o nome do campo.
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.lightCaption.copyWith(color: accent),
                ),
                SizedBox(height: labelGap),
                child,
              ],
            ),
          ),
          if (footer != null) ...[const SizedBox(height: 6), footer!],
        ],
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          const Icon(
            Icons.error_rounded,
            size: 20,
            color: AppColors.dangerStrong,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.sectionSubtitle.copyWith(
                color: AppColors.dangerStrong,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FoundAllergens extends StatelessWidget {
  const _FoundAllergens(this.found);

  final List<TypedAllergen> found;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Encontrado enquanto você digita', style: _Styles.cardTitle),
        const SizedBox(height: 12),
        if (found.isEmpty)
          const Text(
            'Nenhum alergênico reconhecido até agora.',
            style: AppTextStyles.sectionSubtitle,
          )
        else
          Semantics(
            liveRegion: true,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final item in found) _FoundTag(item)],
            ),
          ),
      ],
    );
  }
}

class _FoundTag extends StatelessWidget {
  const _FoundTag(this.item);

  final TypedAllergen item;

  @override
  Widget build(BuildContext context) {
    final name = item.allergy.name;
    if (!item.inProfile) {
      return AllergenTag(
        '$name · não está no seu perfil',
        kind: AllergenTagKind.neutral,
      );
    }
    return item.isTrace
        ? AllergenTag('$name · pode conter', kind: AllergenTagKind.trace)
        : AllergenTag(
            '$name · ${item.excerpt}',
            kind: AllergenTagKind.allergen,
          );
  }
}
