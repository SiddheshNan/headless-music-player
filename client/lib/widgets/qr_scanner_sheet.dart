import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../utils/formatters.dart';

/// Opens a modal QR scanner sheet and returns a normalized server URL, or `null` if cancelled.
Future<String?> showQrScannerSheet(BuildContext context) {
  return showFSheet<String>(
    context: context,
    side: FLayout.btt,
    mainAxisMaxRatio: 0.82,
    builder: (context) => const _QrScannerSheet(),
  );
}

class _QrScannerSheet extends StatefulWidget {
  const _QrScannerSheet();

  @override
  State<_QrScannerSheet> createState() => _QrScannerSheetState();
}

class _QrScannerSheetState extends State<_QrScannerSheet> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _handled = false;
  bool _torchOn = false;
  String? _invalidScanMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;

      final normalized = normalizeServerUrl(raw);
      if (normalized != null) {
        _handled = true;
        Navigator.of(context).pop(normalized);
        return;
      }
      if (mounted) {
        setState(() {
          _invalidScanMessage = 'Scanned QR is not a valid player address.';
        });
      }
    }
  }

  Future<void> _toggleTorch() async {
    await _controller.toggleTorch();
    if (!mounted) return;
    setState(() => _torchOn = !_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scan Player QR',
                          style: typography.body.lg.copyWith(
                            color: colors.foreground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Open Settings in the web UI to display the QR code.',
                          style: typography.body.xs.copyWith(color: colors.mutedForeground),
                        ),
                      ],
                    ),
                  ),
                  FButton.icon(
                    variant: FButtonVariant.ghost,
                    size: FButtonSizeVariant.sm,
                    onPress: _toggleTorch,
                    child: Icon(
                      _torchOn ? FLucideIcons.flashlight : FLucideIcons.flashlightOff,
                      size: 18,
                      color: _torchOn ? colors.primary : colors.mutedForeground,
                    ),
                  ),
                  const SizedBox(width: 4),
                  FButton.icon(
                    variant: FButtonVariant.ghost,
                    size: FButtonSizeVariant.sm,
                    onPress: () => Navigator.of(context).pop(),
                    child: Icon(FLucideIcons.x, size: 18, color: colors.mutedForeground),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        controller: _controller,
                        onDetect: _onDetect,
                        errorBuilder: (context, error) => Container(
                          color: colors.secondary,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(FLucideIcons.cameraOff, size: 36, color: colors.mutedForeground),
                              const SizedBox(height: 12),
                              Text(
                                'Camera unavailable',
                                style: typography.body.md.copyWith(
                                  color: colors.foreground,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Allow camera access in Android settings to scan QR codes.',
                                textAlign: TextAlign.center,
                                style: typography.body.xs.copyWith(color: colors.mutedForeground),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: colors.primary.withValues(alpha: 0.9),
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_invalidScanMessage != null) ...[
                const SizedBox(height: 12),
                FAlert(
                  variant: FAlertVariant.destructive,
                  icon: const Icon(FLucideIcons.circleAlert, size: 16),
                  title: Text(_invalidScanMessage!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
