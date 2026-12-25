import 'package:flutter/services.dart';

/// "901234567" → "90 123 45 67". +998 prefiksi maydon tashqarisida ko'rsatiladi.
class UzPhoneInputFormatter extends TextInputFormatter {
  static const maxDigits = 9;

  static String digitsOf(String text) => text.replaceAll(RegExp(r'\D'), '');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = digitsOf(newValue.text);
    // Foydalanuvchi to'liq raqamni (998...) joylashtirsa.
    if (digits.length > maxDigits && digits.startsWith('998')) {
      digits = digits.substring(3);
    }
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);

    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 2 || i == 5 || i == 7) buf.write(' ');
      buf.write(digits[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
