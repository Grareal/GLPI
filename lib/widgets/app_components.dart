import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';

enum AppStatusTone { neutral, primary, success, warning, error }

String appUserSafeError(
  String? raw, {
  String fallback =
      'No fue posible completar la operación. Inténtalo de nuevo.',
}) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return fallback;
  final lower = value.toLowerCase();
  if (lower.contains('403') || lower.contains('right_missing')) {
    return 'Tu perfil de GLPI no tiene permisos para esta operación.';
  }
  const technicalMarkers = [
    'exception',
    'stack trace',
    'http ',
    'http:',
    'https:',
    'socket',
    'clientexception',
    'formatexception',
    'statuscode',
    '<html',
    '{"',
    '[{',
  ];
  if (technicalMarkers.any(lower.contains) || value.length > 180) {
    return fallback;
  }
  return value;
}

class AppPageList extends StatelessWidget {
  const AppPageList({
    super.key,
    required this.children,
    this.controller,
    this.physics,
    this.padding,
  });

  final List<Widget> children;
  final ScrollController? controller;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: controller,
      physics: physics,
      padding: EdgeInsets.zero,
      children: [
        AppResponsiveContent(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    );
  }
}

class AppResponsiveContent extends StatelessWidget {
  const AppResponsiveContent({
    super.key,
    required this.child,
    this.padding,
    this.maxWidth = AppSizes.maxContentWidth,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding:
              padding ??
              const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xxl,
              ),
          child: child,
        ),
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(
                onTap: onTap,
                focusColor: Theme.of(context).colorScheme.primaryContainer,
                child: content,
              ),
      ),
    );
  }
}

class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: AppRadius.smallBorder,
            ),
            child: Icon(icon, size: AppSizes.icon, color: scheme.primary),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}

class AppStatusChip extends StatelessWidget {
  const AppStatusChip({
    super.key,
    required this.label,
    this.icon,
    this.tone = AppStatusTone.neutral,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final AppStatusTone tone;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = switch (tone) {
      AppStatusTone.neutral => scheme.onSurfaceVariant,
      AppStatusTone.primary => scheme.primary,
      AppStatusTone.success =>
        dark ? const Color(0xFF86EFAC) : AppColors.success,
      AppStatusTone.warning =>
        dark ? const Color(0xFFFCD34D) : AppColors.warning,
      AppStatusTone.error => scheme.error,
    };
    final background = tone == AppStatusTone.neutral
        ? scheme.surfaceContainer
        : foreground.withValues(alpha: .10);

    return Semantics(
      label: 'Estado: $label',
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadius.smallBorder,
          border: Border.all(color: foreground.withValues(alpha: .22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: AppSizes.iconSmall, color: foreground),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppMetricCard extends StatelessWidget {
  const AppMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tone = AppStatusTone.primary,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final AppStatusTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final signal = switch (tone) {
      AppStatusTone.success =>
        dark ? const Color(0xFF86EFAC) : AppColors.success,
      AppStatusTone.warning =>
        dark ? const Color(0xFFFCD34D) : AppColors.warning,
      AppStatusTone.error => scheme.error,
      AppStatusTone.primary => scheme.primary,
      AppStatusTone.neutral => scheme.onSurfaceVariant,
    };
    return AppCard(
      onTap: onTap,
      semanticLabel: '$label: $value',
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: signal.withValues(alpha: .10),
              borderRadius: AppRadius.mediumBorder,
            ),
            child: Icon(icon, color: signal, size: AppSizes.iconLarge),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xxs),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AppStateView extends StatelessWidget {
  const AppStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.tone = AppStatusTone.neutral,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          children: [
            AppStatusChip(label: title, icon: icon, tone: tone),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (onAction != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class AppSkeletonList extends StatefulWidget {
  const AppSkeletonList({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  State<AppSkeletonList> createState() => _AppSkeletonListState();
}

class _AppSkeletonListState extends State<AppSkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final color = Color.lerp(
            scheme.surfaceContainer,
            scheme.surfaceContainerHigh,
            _controller.value,
          )!;
          return Column(
            children: List.generate(
              widget.itemCount,
              (index) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: AppRadius.mediumBorder,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FractionallySizedBox(
                                widthFactor: .58,
                                child: Container(height: 12, color: color),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              FractionallySizedBox(
                                widthFactor: .82,
                                child: Container(height: 10, color: color),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class AppDetailRow extends StatelessWidget {
  const AppDetailRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final displayed = value.trim().isEmpty ? 'N/D' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            TextSpan(text: displayed),
          ],
        ),
      ),
    );
  }
}
