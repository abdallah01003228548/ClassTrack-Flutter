import 'dart:async';

import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// QR scanner for the class join code (P6 on-device AI).
///
/// `mobile_scanner` uses Google ML Kit barcode scanning on Android, so the
/// QR code is recognised on the student's phone with no network call. The
/// scanned string is returned to the previous screen with
/// [Navigator.pop].
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
  );
  bool _handled = false;

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled || capture.barcodes.isEmpty) {
      return;
    }
    final value = capture.barcodes.first.rawValue;
    if (value == null || value.trim().isEmpty) {
      return;
    }
    _handled = true;
    Navigator.of(context).pop(value.trim());
  }

  Future<void> _retry() async {
    try {
      await _controller.stop();
      await _controller.start();
    } catch (_) {
      // The controller state still carries the error, so the error card
      // below stays visible with its Back action.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR code')),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: MobileScanner(controller: _controller, onDetect: _onDetect),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: ValueListenableBuilder<MobileScannerState>(
              valueListenable: _controller,
              builder: (
                BuildContext context,
                MobileScannerState state,
                Widget? child,
              ) {
                if (state.error != null) {
                  return StateCard(
                    icon: Icons.no_photography_outlined,
                    title: 'Camera unavailable',
                    message: 'ClassTrack needs camera permission to scan the '
                        'join QR code. Allow the camera, then retry, or '
                        'go back and type the code instead.',
                    actionLabel: 'Retry',
                    onAction: _retry,
                    color: AppColors.error,
                  );
                }
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.qr_code_scanner,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Point the camera at your teacher\'s QR code. '
                            'It is read on your phone with ML Kit.',
                            style: TextStyle(
                              color: AppColors.muted,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
