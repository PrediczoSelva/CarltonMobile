import 'package:flutter/services.dart';

class CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = _digits(newValue.text);
    final limitedDigits = digits.length > 16 ? digits.substring(0, 16) : digits;
    final formatted = _groupCardDigits(limitedDigits);
    return TextEditingValue(
      text: formatted,
      selection: _formattedSelection(newValue, limitedDigits, _groupCardDigits),
      composing: TextRange.empty,
    );
  }
}

class CardExpiryInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = _digits(newValue.text);
    final limitedDigits = digits.length > 4 ? digits.substring(0, 4) : digits;
    String format(String value) => value.length >= 2
        ? '${value.substring(0, 2)}/${value.substring(2)}'
        : value;

    return TextEditingValue(
      text: format(limitedDigits),
      selection: _formattedSelection(newValue, limitedDigits, format),
      composing: TextRange.empty,
    );
  }
}

String _digits(String value) => value.replaceAll(RegExp(r'\D'), '');

String _groupCardDigits(String digits) {
  final groups = <String>[];
  for (var start = 0; start < digits.length; start += 4) {
    final end = (start + 4).clamp(0, digits.length);
    groups.add(digits.substring(start, end));
  }
  return groups.join(' ');
}

TextSelection _formattedSelection(
  TextEditingValue value,
  String digits,
  String Function(String) format,
) {
  if (!value.selection.isValid) {
    return TextSelection.collapsed(offset: format(digits).length);
  }

  int mapOffset(int offset) {
    final safeOffset = offset.clamp(0, value.text.length);
    final digitsBeforeOffset = _digits(value.text.substring(0, safeOffset));
    final limitedOffset = digitsBeforeOffset.length.clamp(0, digits.length);
    return format(digits.substring(0, limitedOffset)).length;
  }

  return TextSelection(
    baseOffset: mapOffset(value.selection.baseOffset),
    extentOffset: mapOffset(value.selection.extentOffset),
    affinity: value.selection.affinity,
    isDirectional: value.selection.isDirectional,
  );
}
