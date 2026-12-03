import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'camera_background.dart';

class CameraPreviewBackground extends StatefulWidget {
  const CameraPreviewBackground({
    super.key,
    this.facing = CameraFacing.back,
    this.onBarcodeDetected,
  });

  final CameraFacing facing;
  final ValueChanged<String>? onBarcodeDetected;

  @override
  State<CameraPreviewBackground> createState() =>
      _CameraPreviewBackgroundState();
}

class _CameraPreviewBackgroundState extends State<CameraPreviewBackground> {
  late final MobileScannerController _controller = MobileScannerController(
    facing: widget.facing,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      // RF06: o conteúdo do QR é interpretado por ProductCode.
      BarcodeFormat.qrCode,
    ],
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CameraPreviewBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.facing != widget.facing) {
      _controller.switchCamera(SelectCamera(facingDirection: widget.facing));
    }
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        widget.onBarcodeDetected?.call(value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controller,
      onDetect: _onDetect,
      placeholderBuilder: (_) => const CameraBackground(),
      errorBuilder: (_, _) => const CameraBackground(),
    );
  }
}
