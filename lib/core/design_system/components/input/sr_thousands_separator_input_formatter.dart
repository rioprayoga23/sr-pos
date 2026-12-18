import 'package:flutter/services.dart';

/// Formats typed numbers with Indonesian thousands and decimal separators.
///
/// Thousands are grouped with periods (`1.000`) and decimal values use a
/// comma (`1.000,5`).
final class SrThousandsSeparatorInputFormatter extends TextInputFormatter {
  const SrThousandsSeparatorInputFormatter({this.allowDecimal = true});

  final bool allowDecimal;

  static String formatValue(num value, {bool allowDecimal = true}) {
    if (!value.isFinite) return '';

    final sign = value < 0 ? '-' : '';
    final absoluteValue = value.abs();
    final canonicalValue = allowDecimal
        ? absoluteValue
              .toStringAsFixed(6)
              .replaceFirst(RegExp(r'0+$'), '')
              .replaceFirst(RegExp(r'\.$'), '')
        : absoluteValue.round().toString();
    final parts = canonicalValue.split('.');
    final integerPart = _normalizeIntegerDigits(parts.first);
    final decimalPart = allowDecimal && parts.length > 1 ? parts[1] : '';

    return '$sign${_groupIntegerDigits(integerPart)}'
        '${decimalPart.isEmpty ? '' : ',$decimalPart'}';
  }

  static double? parseDecimal(String value) {
    final normalized = value.trim().replaceAll('.', '').replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    return parsed?.isFinite == true ? parsed : null;
  }

  static int? parseInteger(String value) {
    final normalized = value.trim().replaceAll('.', '').replaceAll(',', '');
    return int.tryParse(normalized);
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;

    final formatted = _formatInput(newValue.text);
    final selection = newValue.selection;
    if (!selection.isValid) {
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection(
        baseOffset: _formattedOffset(
          rawText: newValue.text,
          formattedText: formatted,
          offset: selection.baseOffset,
        ),
        extentOffset: _formattedOffset(
          rawText: newValue.text,
          formattedText: formatted,
          offset: selection.extentOffset,
        ),
        affinity: selection.affinity,
        isDirectional: selection.isDirectional,
      ),
    );
  }

  String _formatInput(String value) {
    if (value.isEmpty) return '';

    final decimalSeparatorIndex = allowDecimal ? value.indexOf(',') : -1;
    final rawIntegerPart = decimalSeparatorIndex < 0
        ? value
        : value.substring(0, decimalSeparatorIndex);
    final integerDigits = _digitsOnly(rawIntegerPart);
    final normalizedInteger = _normalizeIntegerDigits(
      integerDigits.isEmpty && decimalSeparatorIndex >= 0 ? '0' : integerDigits,
    );
    final formattedInteger = _groupIntegerDigits(normalizedInteger);

    if (decimalSeparatorIndex < 0) return formattedInteger;

    final decimalDigits = _digitsOnly(
      value.substring(decimalSeparatorIndex + 1),
    );
    return '$formattedInteger,$decimalDigits';
  }

  int _formattedOffset({
    required String rawText,
    required String formattedText,
    required int offset,
  }) {
    final safeOffset = offset.clamp(0, rawText.length).toInt();
    final prefix = rawText.substring(0, safeOffset);
    final digitCount = _digitsOnly(prefix).length;
    final commaBeforeCursor = allowDecimal && prefix.contains(',');
    if (digitCount == 0 && !commaBeforeCursor) return 0;

    if (commaBeforeCursor) {
      final integerPart = rawText.split(',').first;
      final integerDigitCount = _digitsOnly(integerPart).length;
      if (digitCount <= integerDigitCount) {
        final commaIndex = formattedText.indexOf(',');
        if (commaIndex >= 0) return commaIndex + 1;
      }
    }

    var seenDigits = 0;
    for (var index = 0; index < formattedText.length; index++) {
      if (_isDigit(formattedText.codeUnitAt(index))) {
        seenDigits++;
        if (seenDigits == digitCount) return index + 1;
      }
    }
    return formattedText.length;
  }

  static String _digitsOnly(String value) =>
      value.replaceAll(RegExp('[^0-9]'), '');

  static String _normalizeIntegerDigits(String digits) {
    if (digits.isEmpty) return '';
    final normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    return normalized.isEmpty ? '0' : normalized;
  }

  static String _groupIntegerDigits(String digits) =>
      digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

  static bool _isDigit(int codeUnit) => codeUnit >= 48 && codeUnit <= 57;
}
