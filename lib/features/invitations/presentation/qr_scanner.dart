import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Builds the camera view that reports each QR it reads as raw text.
typedef QrScannerBuilder = Widget Function(ValueChanged<String> onScanned);

/// Scanning needs a camera plugin, which this app sets up only for Android
/// and iOS. Elsewhere (web, Windows) joining is by typing the code.
final qrScanAvailableProvider = Provider<bool>(
  (ref) =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS),
);

/// Tests replace the camera with a widget that reports a fixed QR.
final qrScannerBuilderProvider = Provider<QrScannerBuilder>(
  (ref) =>
      (onScanned) => CameraQrScanner(onScanned: onScanned),
);

/// Camera preview that reads QR codes only.
class CameraQrScanner extends StatefulWidget {
  const CameraQrScanner({super.key, required this.onScanned});

  final ValueChanged<String> onScanned;

  @override
  State<CameraQrScanner> createState() => _CameraQrScannerState();
}

class _CameraQrScannerState extends State<CameraQrScanner> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    // The same QR stays in view for many frames: report it once.
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controller,
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          if (barcode.rawValue case final raw?) {
            widget.onScanned(raw);
            return;
          }
        }
      },
      errorBuilder: (context, error) => _ScannerError(
        error.errorCode == MobileScannerErrorCode.permissionDenied
            ? 'Sin permiso para usar la cámara. Actívalo en los ajustes del '
                  'móvil o escribe el código.'
            : 'No se ha podido abrir la cámara. Escribe el código.',
      ),
    );
  }
}

class _ScannerError extends StatelessWidget {
  const _ScannerError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
