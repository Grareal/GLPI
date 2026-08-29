import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
import 'app_components.dart';

Future<Uint8List?> showSignaturePadDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
}) {
  return showDialog<Uint8List>(
    context: context,
    builder: (dialogContext) {
      return _SignaturePadDialog(title: title, subtitle: subtitle);
    },
  );
}

class _SignaturePadDialog extends StatefulWidget {
  const _SignaturePadDialog({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  State<_SignaturePadDialog> createState() => _SignaturePadDialogState();
}

class _SignaturePadDialogState extends State<_SignaturePadDialog> {
  final SignatureController _controller = SignatureController(
    penStrokeWidth: 2.6,
    penColor: AppColors.primaryBlue,
    exportBackgroundColor: Colors.white,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveSignature() async {
    if (_controller.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Captura una firma antes de guardar.')),
      );
      return;
    }

    final bytes = await _controller.toPngBytes();
    if (!mounted || bytes == null) return;
    Navigator.pop(context, bytes);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSectionHeader(
                title: widget.title,
                subtitle: widget.subtitle,
                icon: Icons.draw_outlined,
              ),
              const SizedBox(height: AppSpacing.md),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => AppStatusChip(
                  label: _controller.isEmpty ? 'Sin firma' : 'Firma capturada',
                  icon: _controller.isEmpty
                      ? Icons.pending_outlined
                      : Icons.check_circle_outline,
                  tone: _controller.isEmpty
                      ? AppStatusTone.neutral
                      : AppStatusTone.success,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) => Container(
                  height: constraints.maxWidth >= 600 ? 320 : 260,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppRadius.largeBorder,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: AppRadius.largeBorder,
                    child: Signature(
                      controller: _controller,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: _controller.clear,
                    icon: const Icon(Icons.cleaning_services_outlined),
                    label: const Text('Limpiar'),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton.icon(
                    onPressed: _saveSignature,
                    icon: const Icon(Icons.draw_outlined),
                    label: const Text('Guardar firma'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
