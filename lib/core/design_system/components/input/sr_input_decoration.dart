import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/components/shared/sr_component_metrics.dart';
import 'package:sr_pos/core/design_system/components/shared/sr_component_text_styles.dart';
import 'package:sr_pos/core/design_system/components/sr_component_size.dart';
import 'package:sr_pos/core/design_system/foundations/sr_borders.dart';
import 'package:sr_pos/core/design_system/foundations/sr_radii.dart';
import 'package:sr_pos/core/design_system/foundations/sr_sizing.dart';
import 'package:sr_pos/core/design_system/foundations/sr_spacing.dart';
import 'package:sr_pos/core/design_system/foundations/sr_typography.dart';

/// Builds the shared decoration used by SR-POS text-like inputs.
///
/// Kept out of the public barrel: application code should consume a component
/// rather than composing a visually similar field from this helper.
InputDecoration srInputDecoration(
  BuildContext context, {
  String? labelText,
  bool isRequired = false,
  String? hintText,
  String? helperText,
  String? errorText,
  Widget? prefixIcon,
  Widget? suffixIcon,
  required TextStyle valueStyle,
  Color? fillColor,
  SrComponentSize size = SrComponentSize.medium,
  bool compact = false,
}) {
  final colors = Theme.of(context).colorScheme;
  const radius = BorderRadius.all(Radius.circular(SrRadii.medium));
  final contentPadding = compact
      ? const EdgeInsets.symmetric(
          horizontal: SrSpacing.space8,
          vertical: SrSpacing.space4,
        )
      : size == SrComponentSize.small
      ? const EdgeInsets.symmetric(
          horizontal: SrComponentMetrics.smallInputHorizontalPadding,
          vertical: SrComponentMetrics.smallInputVerticalPadding,
        )
      : const EdgeInsets.symmetric(
          horizontal: SrSpacing.space16,
          vertical: SrSpacing.space12,
        );
  final placeholderStyle = SrComponentTextStyles.inputPlaceholder(
    context,
    valueStyle: valueStyle,
  );
  final helperStyle = size == SrComponentSize.small || compact
      ? SrTypography.bodyExtraSmall.copyWith(color: colors.onSurfaceVariant)
      : null;
  final helper = helperText == null
      ? null
      : size == SrComponentSize.small || compact
      ? Transform.translate(
          offset: Offset(
            (Directionality.of(context) == TextDirection.rtl ? 1 : -1) *
                (contentPadding.left + SrSpacing.space4),
            0,
          ),
          child: Text(
            helperText,
            style: helperStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        )
      : null;
  final error = errorText == null
      ? null
      : size == SrComponentSize.small || compact
      ? srInputErrorWidget(context, errorText, size: size, compact: compact)
      : null;
  // Keep the floating label visually separated from the outline on every
  // outlined input variant.
  const labelGapPadding = SrSpacing.space8;

  return InputDecoration(
    label: isRequired && labelText != null
        ? srInputLabelText(
            labelText,
            isRequired: true,
            requiredIndicatorColor: colors.error,
          )
        : null,
    labelText: isRequired ? null : labelText,
    hintText: hintText,
    helper: errorText == null ? helper : null,
    helperText: size == SrComponentSize.small || compact ? null : helperText,
    helperStyle: helperStyle,
    error: error,
    errorText: size == SrComponentSize.small || compact ? null : errorText,
    labelStyle: placeholderStyle,
    hintStyle: placeholderStyle,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    isDense: compact,
    prefixIconConstraints: compact
        ? const BoxConstraints(
            minWidth: SrSizing.size32,
            minHeight: SrSizing.size32,
          )
        : null,
    filled: true,
    fillColor: fillColor ?? colors.surfaceContainerLow,
    contentPadding: contentPadding,
    border: OutlineInputBorder(
      borderRadius: radius,
      gapPadding: labelGapPadding,
      borderSide: BorderSide(color: colors.outline, width: SrBorders.thin),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: radius,
      gapPadding: labelGapPadding,
      borderSide: BorderSide(color: colors.outline, width: SrBorders.thin),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: radius,
      gapPadding: labelGapPadding,
      borderSide: BorderSide(color: colors.primary, width: SrBorders.focus),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: radius,
      gapPadding: labelGapPadding,
      borderSide: BorderSide(color: colors.error, width: SrBorders.thin),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: radius,
      gapPadding: labelGapPadding,
      borderSide: BorderSide(color: colors.error, width: SrBorders.focus),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: radius,
      gapPadding: labelGapPadding,
      borderSide: BorderSide(
        color: colors.outlineVariant,
        width: SrBorders.thin,
      ),
    ),
  );
}

/// Builds a field label with an optional semantic required marker.
Widget srInputLabelText(
  String label, {
  TextStyle? style,
  required Color requiredIndicatorColor,
  bool isRequired = false,
}) {
  return Text.rich(
    TextSpan(
      children: [
        TextSpan(text: label),
        if (isRequired)
          TextSpan(
            text: ' *',
            style: TextStyle(color: requiredIndicatorColor),
          ),
      ],
    ),
    style: style,
  );
}

/// Renders validation copy with the same leading edge as small-field helpers.
Widget srInputErrorWidget(
  BuildContext context,
  String message, {
  required SrComponentSize size,
  bool compact = false,
}) {
  final colors = Theme.of(context).colorScheme;
  final isCompact = size == SrComponentSize.small || compact;
  final text = Text(
    message,
    style: (isCompact ? SrTypography.bodyExtraSmall : SrTypography.bodySmall)
        .copyWith(color: colors.error),
    maxLines: isCompact ? 1 : null,
    overflow: isCompact ? TextOverflow.ellipsis : null,
  );
  if (!isCompact) return text;

  final contentPadding = SrComponentMetrics.smallInputHorizontalPadding;
  return Transform.translate(
    offset: Offset(
      (Directionality.of(context) == TextDirection.rtl ? 1 : -1) *
          (contentPadding + SrSpacing.space4),
      0,
    ),
    child: text,
  );
}
