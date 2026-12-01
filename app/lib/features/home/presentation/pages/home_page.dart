import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../allergen_check/domain/usecases/check_barcode_allergens.dart';
import '../../../allergen_check/domain/usecases/contribute_product_ingredients.dart';
import '../../../allergen_check/presentation/pages/allergen_result_page.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import '../widgets/camera_preview_background.dart';
import '../widgets/home_bottom_bar.dart';
import '../widgets/home_top_bar.dart';
import '../widgets/manual_entry_button.dart';
import '../widgets/scan_frame.dart';
import '../widgets/scan_hint.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.repository,
    required this.checkBarcode,
    required this.submitIngredients,
  });

  final ProfileRepository repository;
  final Future<BarcodeCheck> Function(String barcode) checkBarcode;
  final IngredientsSubmission submitIngredients;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String _emptyProfileLabel = 'Monte seu perfil';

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

  Future<void> _onBarcodeDetected(String barcode) async {
    if (_showingResult) return;
    _showingResult = true;

    final check = widget.checkBarcode(barcode);
    final shouldOpenProfile = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AllergenResultPage(
          barcode: barcode,
          check: check,
          profile: _profile,
          onSubmitIngredients: widget.submitIngredients,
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
                const Spacer(flex: 3),
                const ScanFrame(),
                const SizedBox(height: 36),
                const ScanHint(),
                const Spacer(flex: 2),
                const ManualEntryButton(),
                const Spacer(flex: 1),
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
