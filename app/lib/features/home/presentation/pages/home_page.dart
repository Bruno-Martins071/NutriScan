import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/di/dependencies.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../allergen_check/presentation/widgets/allergen_result_sheet.dart';
import '../widgets/camera_preview_background.dart';
import '../widgets/home_bottom_bar.dart';
import '../widgets/home_top_bar.dart';
import '../widgets/manual_entry_button.dart';
import '../widgets/scan_frame.dart';
import '../widgets/scan_hint.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Dados mockados
  static const String _profileInitial = 'A';
  static const String _restrictionsLabel = 'Glúten · Lactose';

  CameraFacing _facing = CameraFacing.back;
  bool _showingResult = false;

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

    final check = Dependencies.checkBarcodeAllergens(barcode);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => AllergenResultSheet(barcode: barcode, check: check),
    );
    _showingResult = false;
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
                ),
                const Spacer(flex: 3),
                const ScanFrame(),
                const SizedBox(height: 36),
                const ScanHint(),
                const Spacer(flex: 2),
                const ManualEntryButton(),
                const Spacer(flex: 1),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: HomeBottomBar(restrictionsLabel: _restrictionsLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
