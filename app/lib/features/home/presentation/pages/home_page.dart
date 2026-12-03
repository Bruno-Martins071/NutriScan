import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../allergen_check/domain/usecases/check_barcode_allergens.dart';
import '../../../allergen_check/domain/usecases/contribute_product_ingredients.dart';
import '../../../allergen_check/presentation/pages/allergen_result_page.dart';
import '../../../allergen_check/domain/usecases/breakdown_ingredients.dart';
import '../../../allergen_check/domain/usecases/find_typed_allergens.dart';
import '../../../allergen_check/presentation/pages/ingredients_entry_page.dart';
import '../../../product/domain/entities/product_code.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import '../widgets/camera_preview_background.dart';
import '../widgets/home_bottom_bar.dart';
import '../widgets/home_top_bar.dart';
import '../widgets/scan_area.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.repository,
    required this.checkBarcode,
    required this.submitIngredients,
    this.findTypedAllergens,
    this.breakdownIngredients,
  });

  final ProfileRepository repository;
  final Future<BarcodeCheck> Function(String barcode) checkBarcode;
  final IngredientsSubmission submitIngredients;
  final TypedAllergensFinder? findTypedAllergens;
  final IngredientsBreakdownLoader? breakdownIngredients;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String _emptyProfileLabel = 'Monte seu perfil';
  static const String _notAProductMessage =
      'Este código não identifica um produto. Aponte para o código de barras '
      'da embalagem.';
  // A câmera relê o mesmo QR várias vezes por segundo: avisa uma vez só.
  static const Duration _notAProductCooldown = Duration(seconds: 4);

  DateTime? _lastNotAProductWarning;

  CameraFacing _facing = CameraFacing.back;
  UserProfile? _profile;
  bool _showingResult = false;

  String get _profileInitial => _profile?.initial ?? '';

  String get _restrictionsLabel {
    final label = _profile?.restrictionsLabel() ?? '';
    return label.isEmpty ? _emptyProfileLabel : label;
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await widget.repository.getProfile();
      if (mounted) setState(() => _profile = profile);
    } catch (_) {
      if (mounted) setState(() => _profile = null);
    }
  }

  void _switchCamera() {
    setState(() {
      _facing = _facing == CameraFacing.back
          ? CameraFacing.front
          : CameraFacing.back;
    });
  }

  Future<void> _onBarcodeDetected(String scanned) async {
    if (_showingResult) return;
    final barcode = ProductCode.parse(scanned);
    if (barcode == null) {
      _warnNotAProduct();
      return;
    }
    _showingResult = true;
    await _showResult(barcode: barcode, checkBarcode: widget.checkBarcode);
  }

  void _warnNotAProduct() {
    final now = DateTime.now();
    final last = _lastNotAProductWarning;
    if (last != null && now.difference(last) < _notAProductCooldown) return;
    _lastNotAProductWarning = now;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(_notAProductMessage),
        ),
      );
  }

  /// "Código não lê?": a pessoa digita os ingredientes e vê o semáforo como
  /// numa leitura. Sem código, nada é salvo nem compartilhado.
  Future<void> _typeIngredients() async {
    if (_showingResult) return;
    _showingResult = true;

    final typed = await IngredientsEntryPage.open(
      context,
      findAllergens: widget.findTypedAllergens,
    );
    if (typed == null || !mounted) {
      _showingResult = false;
      return;
    }

    await _showResult(
      barcode: '',
      checkBarcode: (barcode) => widget.submitIngredients(
        barcode: barcode,
        name: typed.name,
        brand: '',
        ingredientsText: typed.ingredientsText,
      ),
    );
  }

  Future<void> _showResult({
    required String barcode,
    required Future<BarcodeCheck> Function(String barcode) checkBarcode,
  }) async {
    final shouldOpenProfile = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AllergenResultPage(
          barcode: barcode,
          checkBarcode: checkBarcode,
          profile: _profile,
          onSubmitIngredients: widget.submitIngredients,
          findTypedAllergens: widget.findTypedAllergens,
          breakdownIngredients: widget.breakdownIngredients,
        ),
      ),
    );
    _showingResult = false;
    if (shouldOpenProfile == true && mounted) await _openProfile();
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).pushNamed(AppRoutes.profile);
    await _loadProfile();
  }

  void _openHistory() {
    Navigator.of(context).pushNamed(AppRoutes.history);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreviewBackground(
            facing: _facing,
            onBarcodeDetected: _onBarcodeDetected,
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 8),
                HomeTopBar(
                  profileInitial: _profileInitial,
                  restrictionsLabel: _restrictionsLabel,
                  onSwitchCameraTap: _switchCamera,
                  onProfileTap: _openProfile,
                ),
                Expanded(child: ScanArea(onManualEntryTap: _typeIngredients)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: HomeBottomBar(
                    restrictionsLabel: _restrictionsLabel,
                    onProfileTap: _openProfile,
                    onHistoryTap: _openHistory,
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
