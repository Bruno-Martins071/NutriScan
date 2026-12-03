import 'package:flutter/material.dart';

import 'manual_entry_button.dart';
import 'scan_frame.dart';
import 'scan_hint.dart';

/// Moldura, instruções e "Digitar ingredientes" no espaço entre as barras da
/// câmera (RNF08). A moldura encolhe para caber em telas baixas; com o
/// celular deitado, moldura e instruções ficam lado a lado. Se nem assim
/// couber (fonte muito grande), a área rola.
class ScanArea extends StatelessWidget {
  const ScanArea({super.key, this.onManualEntryTap});

  final VoidCallback? onManualEntryTap;

  static const double _maxFrame = 300;
  static const double _minFrame = 140;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape = constraints.maxWidth > constraints.maxHeight;
        final content = isLandscape
            ? _landscape(constraints)
            : _portrait(constraints, textScale);

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth,
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: content,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _portrait(BoxConstraints constraints, double textScale) {
    // Altura aproximada das instruções e do botão, que crescem com a fonte.
    final textHeight = 120 + 80 * textScale;
    final frame = _clampFrame(
      constraints.maxWidth - 48,
      constraints.maxHeight - textHeight,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScanFrame(size: frame),
        SizedBox(height: frame < 220 ? 20 : 36),
        const ScanHint(),
        const SizedBox(height: 24),
        ManualEntryButton(onTap: onManualEntryTap),
      ],
    );
  }

  Widget _landscape(BoxConstraints constraints) {
    final frame = _clampFrame(
      constraints.maxWidth * 0.45,
      constraints.maxHeight - 24,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ScanFrame(size: frame),
        const SizedBox(width: 24),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ScanHint(),
                const SizedBox(height: 20),
                ManualEntryButton(onTap: onManualEntryTap),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static double _clampFrame(double byWidth, double byHeight) {
    final available = byWidth < byHeight ? byWidth : byHeight;
    return available.clamp(_minFrame, _maxFrame);
  }
}
