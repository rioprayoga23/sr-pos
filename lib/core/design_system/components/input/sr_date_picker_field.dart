import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/components/assets/sr_icon.dart';
import 'package:sr_pos/core/design_system/components/input/sr_text_field.dart';
import 'package:sr_pos/core/design_system/components/sr_component_size.dart';
import 'package:sr_pos/core/design_system/foundations/sr_typography.dart';

/// Read-only date field that opens the themed Material calendar picker.
class SrDatePickerField extends StatelessWidget {
  const SrDatePickerField({
    required this.labelText,
    required this.selectedDate,
    required this.onChanged,
    this.hintText = 'Pilih tanggal',
    this.semanticLabel,
    this.size = SrComponentSize.medium,
    this.firstDate,
    this.lastDate,
    super.key,
  });

  final String labelText;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onChanged;
  final String hintText;
  final String? semanticLabel;
  final SrComponentSize size;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  Widget build(BuildContext context) {
    final effectiveFirstDate = DateUtils.dateOnly(
      firstDate ?? DateTime(1900, 1, 1),
    );
    final effectiveLastDate = DateUtils.dateOnly(
      lastDate ?? DateTime(2100, 12, 31),
    );
    final safeInitialDate = _clampDate(
      DateUtils.dateOnly(selectedDate),
      effectiveFirstDate,
      effectiveLastDate,
    );

    return SrTextField(
      key: ValueKey<DateTime>(DateUtils.dateOnly(selectedDate)),
      labelText: labelText,
      hintText: hintText,
      initialValue: _formatDate(selectedDate),
      semanticLabel: semanticLabel ?? labelText,
      size: size,
      readOnly: true,
      suffixIcon: SrIcon(
        Icons.calendar_today_outlined,
        size: SrIconSize.small,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: safeInitialDate,
          firstDate: effectiveFirstDate,
          lastDate: effectiveLastDate,
          initialEntryMode: DatePickerEntryMode.calendar,
          helpText: labelText,
          cancelText: 'Batal',
          confirmText: 'Pilih',
          builder: (context, child) {
            final theme = Theme.of(context);
            return Theme(
              data: theme.copyWith(
                datePickerTheme: theme.datePickerTheme.copyWith(
                  headerHeadlineStyle: SrTypography.heading2.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              child: child!,
            );
          },
        );
        if (date != null) onChanged(DateUtils.dateOnly(date));
      },
    );
  }

  static DateTime _clampDate(DateTime date, DateTime first, DateTime last) {
    if (date.isBefore(first)) return first;
    if (date.isAfter(last)) return last;
    return date;
  }

  static String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
