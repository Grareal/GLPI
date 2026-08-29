import 'package:flutter/material.dart';

import '../themes/app_tokens.dart';

class AppHeaderBadge extends StatelessWidget {
  const AppHeaderBadge({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: AppRadius.smallBorder,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSizes.iconSmall, color: scheme.primary),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

class AppHeaderBadgeWrap extends StatelessWidget {
  const AppHeaderBadgeWrap({
    super.key,
    required this.children,
    this.spacing = AppSpacing.xs,
    this.runSpacing = AppSpacing.xs,
  });

  final List<Widget> children;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(spacing: spacing, runSpacing: runSpacing, children: children),
  );
}
