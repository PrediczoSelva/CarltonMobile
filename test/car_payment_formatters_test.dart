import 'package:carlton_leisure_app/features/car/presentation/utils/car_payment_formatters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CardNumberInputFormatter', () {
    final formatter = CardNumberInputFormatter();

    test('groups digits in blocks of four', () {
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '1234567812345678',
          selection: TextSelection.collapsed(offset: 16),
        ),
      );

      expect(result.text, '1234 5678 1234 5678');
      expect(result.selection.baseOffset, result.text.length);
    });

    test('limits input to sixteen digits', () {
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '123456781234567890',
          selection: TextSelection.collapsed(offset: 18),
        ),
      );

      expect(result.text, '1234 5678 1234 5678');
    });
  });

  group('CardExpiryInputFormatter', () {
    final formatter = CardExpiryInputFormatter();

    test('inserts the slash after the second month digit', () {
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '12',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );

      expect(result.text, '12/');
      expect(result.selection.baseOffset, 3);
    });

    test('inserts a slash after the month and caps input at four digits', () {
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '123456',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );

      expect(result.text, '12/34');
      expect(result.selection.baseOffset, result.text.length);
    });
  });
}
