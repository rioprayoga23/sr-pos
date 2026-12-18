import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/components/assets/sr_icon.dart';
import 'package:sr_pos/core/design_system/components/shared/sr_component_metrics.dart';
import 'package:sr_pos/core/design_system/components/sr_component_size.dart';
import 'package:sr_pos/core/design_system/foundations/sr_sizing.dart';

enum SrIconButtonVariant { primary, destructive }

/// A circular, icon-only action with the shared minimum touch target.
class SrIconButton extends StatelessWidget {
  const SrIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.variant = SrIconButtonVariant.primary,
    this.size = SrComponentSize.medium,
    this.tooltipMessage,
    this.tooltipTriggerMode,
    this.compact = false,
    super.key,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final SrIconButtonVariant variant;
  final SrComponentSize size;
  final String? tooltipMessage;
  final TooltipTriggerMode? tooltipTriggerMode;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = switch (variant) {
      SrIconButtonVariant.primary => colors.primary,
      SrIconButtonVariant.destructive => colors.error,
    };
    final background = switch (variant) {
      SrIconButtonVariant.primary => colors.primaryContainer,
      SrIconButtonVariant.destructive => colors.errorContainer,
    };

    final iconSize = size == SrComponentSize.small
        ? SrIconSize.small
        : SrIconSize.medium;
    final compactButtonSize = Size.square(SrSizing.size32);
    final button = compact
        ? IconButton(
            onPressed: onPressed,
            tooltip: tooltipMessage == null ? semanticLabel : null,
            style: IconButton.styleFrom(
              foregroundColor: foreground,
              disabledForegroundColor: colors.onSurface.withValues(alpha: 0.38),
              overlayColor: foreground.withValues(alpha: 0.12),
              minimumSize: compactButtonSize,
              fixedSize: compactButtonSize,
              maximumSize: compactButtonSize,
              padding: EdgeInsets.zero,
              shape: const CircleBorder(),
            ),
            icon: Container(
              width: SrSizing.size24,
              height: SrSizing.size24,
              decoration: BoxDecoration(
                color: onPressed == null
                    ? colors.surfaceContainerHighest
                    : background,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: SrIcon(icon, size: iconSize),
            ),
          )
        : IconButton.filledTonal(
            onPressed: onPressed,
            tooltip: tooltipMessage == null ? semanticLabel : null,
            style: IconButton.styleFrom(
              foregroundColor: foreground,
              backgroundColor: background,
              disabledForegroundColor: colors.onSurface.withValues(alpha: 0.38),
              disabledBackgroundColor: colors.surfaceContainerHighest,
              fixedSize: const Size.square(SrSizing.minimumTouchTarget),
              padding: EdgeInsets.zero,
              shape: const CircleBorder(),
            ),
            icon: SrIcon(icon, size: iconSize),
          );

    if (tooltipMessage == null) return button;

    return Semantics(
      label: semanticLabel,
      button: true,
      enabled: onPressed != null,
      child: Tooltip(
        message: tooltipMessage,
        triggerMode: tooltipTriggerMode,
        constraints: const BoxConstraints(
          maxWidth: SrComponentMetrics.compactTooltipMaxWidth,
        ),
        child: ExcludeSemantics(child: button),
      ),
    );
  }
}
