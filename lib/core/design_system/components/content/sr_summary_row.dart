import 'package:flutter/material.dart';

import 'package:sr_pos/core/design_system/foundations/sr_spacing.dart';
import 'package:sr_pos/core/design_system/foundations/sr_typography.dart';

/// Compact label/value row shared by financial and inventory summaries.
/// Supporting text can wrap beside an optional trailing status.
class SrSummaryRow extends StatelessWidget {
  const SrSummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.supportingText,
    this.trailing,
    super.key,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final String? supportingText;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SrSpacing.space4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SrTypography.bodySmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: SrSpacing.space8),
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: SrTypography.actionMedium.copyWith(
                    color: valueColor ?? colors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          if (supportingText != null || trailing != null) ...[
            const SizedBox(height: SrSpacing.space4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (supportingText case final text?)
                  Expanded(
                    child: Text(
                      text,
                      style: SrTypography.bodySmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (trailing case final status?) ...[
                  if (supportingText != null)
                    const SizedBox(width: SrSpacing.space8),
                  status,
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
