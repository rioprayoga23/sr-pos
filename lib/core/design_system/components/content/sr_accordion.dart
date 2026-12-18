import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/components/shared/sr_component_metrics.dart';
import 'package:sr_pos/core/design_system/components/sr_component_size.dart';
import 'package:sr_pos/core/design_system/foundations/sr_borders.dart';
import 'package:sr_pos/core/design_system/foundations/sr_colors.dart';
import 'package:sr_pos/core/design_system/foundations/sr_radii.dart';
import 'package:sr_pos/core/design_system/foundations/sr_spacing.dart';
import 'package:sr_pos/core/design_system/foundations/sr_typography.dart';

/// Controlled disclosure component. The parent owns [expanded].
class SrAccordion extends StatelessWidget {
  const SrAccordion({
    required this.title,
    required this.expanded,
    required this.child,
    this.subtitle,
    this.subtitleWidget,
    this.leading,
    this.size = SrComponentSize.medium,
    this.onExpansionChanged,
    super.key,
  }) : assert(subtitle == null || subtitleWidget == null);

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? leading;
  final SrComponentSize size;
  final bool expanded;
  final ValueChanged<bool>? onExpansionChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isSmall = size == SrComponentSize.small;
    return Semantics(
      container: true,
      button: true,
      enabled: onExpansionChanged != null,
      expanded: expanded,
      label: title,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SrRadii.medium),
          side: BorderSide(color: scheme.outline, width: SrBorders.thin),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: SrColors.transparent,
              child: InkWell(
                onTap: onExpansionChanged == null
                    ? null
                    : () => onExpansionChanged!(!expanded),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: isSmall
                        ? SrComponentMetrics.smallListItemMinHeight
                        : kMinInteractiveDimension,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmall
                          ? SrComponentMetrics.smallListItemHorizontalPadding
                          : SrSpacing.space16,
                      vertical: isSmall
                          ? SrComponentMetrics.smallListItemVerticalPadding
                          : SrSpacing.space12,
                    ),
                    child: Row(
                      children: [
                        if (leading != null) ...[
                          IconTheme(
                            data: IconThemeData(color: scheme.onSurfaceVariant),
                            child: leading!,
                          ),
                          const SizedBox(width: SrSpacing.space12),
                        ],
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      (isSmall
                                              ? SrTypography.actionMedium
                                              : SrTypography.actionLarge)
                                          .copyWith(color: scheme.onSurface),
                                ),
                              ),
                              if (subtitle != null ||
                                  subtitleWidget != null) ...[
                                Text(
                                  ' · ',
                                  maxLines: 1,
                                  style: SrTypography.bodySmall.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                Flexible(
                                  child: DefaultTextStyle.merge(
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SrTypography.bodySmall.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    child: subtitleWidget ?? Text(subtitle!),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: SrSpacing.space12),
                        AnimatedRotation(
                          turns: expanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox(width: double.infinity),
              secondChild: Padding(
                padding: const EdgeInsets.fromLTRB(
                  SrSpacing.space16,
                  0,
                  SrSpacing.space16,
                  SrSpacing.space16,
                ),
                child: child,
              ),
              crossFadeState: expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 200),
              sizeCurve: Curves.easeOut,
            ),
          ],
        ),
      ),
    );
  }
}
