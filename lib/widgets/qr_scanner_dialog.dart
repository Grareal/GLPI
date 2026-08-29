import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';

Future<String?> showQrScannerDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (context) => _QrScannerDialog(title: title, subtitle: subtitle),
  );
}

Future<List<String>?> showMultiQrScannerDialog(
  BuildContext context, {
  String title = 'Escaneo múltiple',
}) {
  return showDialog<List<String>>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _MultiQrScannerDialog(title: title),
  );
}

class MultiScanAccumulator {
  MultiScanAccumulator({this.cooldown = const Duration(milliseconds: 1200)});

  final Duration cooldown;
  final Set<String> _values = {};
  final Map<String, DateTime> _lastSeen = {};

  List<String> get values => List.unmodifiable(_values);

  bool add(String raw, DateTime now) {
    final value = raw.trim();
    if (value.isEmpty) return false;
    final previous = _lastSeen[value];
    _lastSeen[value] = now;
    if (previous != null && now.difference(previous) < cooldown) return false;
    return _values.add(value);
  }
}

class _MultiQrScannerDialog extends StatefulWidget {
  const _MultiQrScannerDialog({required this.title});

  final String title;

  @override
  State<_MultiQrScannerDialog> createState() => _MultiQrScannerDialogState();
}

class _MultiQrScannerDialogState extends State<_MultiQrScannerDialog> {
  final MobileScannerController _controller = MobileScannerController();
  final MultiScanAccumulator _accumulator = MultiScanAccumulator();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _detect(BarcodeCapture capture) {
    var changed = false;
    final now = DateTime.now();
    for (final barcode in capture.barcodes) {
      changed = _accumulator.add(barcode.rawValue ?? '', now) || changed;
    }
    if (changed && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 480,
        height: 480,
        child: Column(
          children: [
            Text('${_accumulator.values.length} activos agregados'),
            const SizedBox(height: 10),
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadius.largeBorder,
                child: MobileScanner(
                  controller: _controller,
                  onDetect: _detect,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _accumulator.values),
          child: const Text('Terminar'),
        ),
      ],
    );
  }
}

class _QrScannerDialog extends StatefulWidget {
  final String title;
  final String subtitle;

  const _QrScannerDialog({required this.title, required this.subtitle});

  @override
  State<_QrScannerDialog> createState() => _QrScannerDialogState();
}

class _QrScannerDialogState extends State<_QrScannerDialog> {
  final MobileScannerController _controller = MobileScannerController();
  bool _hasScanned = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDetection(BarcodeCapture capture) {
    if (_hasScanned || !mounted) return;

    final value = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .whereType<String>()
        .firstWhere((code) => code.isNotEmpty, orElse: () => '');

    if (value.isEmpty) return;

    _hasScanned = true;
    _controller.stop();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
        child: Container(
          decoration: BoxDecoration(
            color:
                Theme.of(context).dialogTheme.backgroundColor ??
                Theme.of(context).cardColor,
            borderRadius: AppRadius.largeBorder,
            border: Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.large),
                  ),
                  color: Theme.of(context).colorScheme.primary,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: AppRadius.mediumBorder,
                      ),
                      child: const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.subtitle,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF111826)
                              : Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerLow,
                          borderRadius: AppRadius.largeBorder,
                          border: Border.all(
                            color: AppColors.primaryBlue.withValues(
                              alpha: 0.10,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.center_focus_strong_rounded,
                              color: AppColors.primaryBlue,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Coloca el QR dentro del recuadro para capturarlo automaticamente.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: Theme.of(
                                    context,
                                  ).textTheme.bodyMedium?.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: AppRadius.largeBorder,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              MobileScanner(
                                controller: _controller,
                                onDetect: _handleDetection,
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    width: 2,
                                  ),
                                  borderRadius: AppRadius.largeBorder,
                                ),
                              ),
                              Center(
                                child: Container(
                                  width: 210,
                                  height: 210,
                                  decoration: BoxDecoration(
                                    borderRadius: AppRadius.largeBorder,
                                    border: Border.all(
                                      color: AppColors.primaryLight,
                                      width: 3,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
