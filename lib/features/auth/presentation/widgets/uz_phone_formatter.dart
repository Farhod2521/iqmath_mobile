import 'package:flutter/services.dart';

/// O'zbekiston telefon raqami maydoni: "+998 " prefiksi ekranda alohida turadi,
/// maydonning o'zida esa 9 ta raqam "(##) ###-##-##" ko'rinishida saqlanadi.
///
/// Foydalanuvchi (yoki Google/Apple tekshiruvchisi) raqamni to'liq —
/// "+998 90 065 14 01" yoki "998900651401" — yozsa yoki qo'ysa (paste),
/// boshidagi 998 olib tashlanadi. Aks holda niqob dastlabki 9 raqamni olib,
/// "(99) 890-06-51" kabi noto'g'ri raqam hosil bo'lardi.
class UzPhoneFormatter extends TextInputFormatter {
  static const int localLength = 9;

  /// Har qanday ko'rinishdagi raqamdan 9 xonali mahalliy qismni ajratadi.
  static String localDigits(String? input) {
    var digits = (input ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length > localLength && digits.startsWith('998')) {
      digits = digits.substring(3);
    }
    if (digits.length > localLength) {
      digits = digits.substring(0, localLength);
    }
    return digits;
  }

  /// 9 (yoki kamroq) raqamni "(##) ###-##-##" ko'rinishiga keltiradi.
  static String format(String? input) {
    final d = localDigits(input);
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 0) b.write('(');
      if (i == 2) b.write(') ');
      if (i == 5 || i == 7) b.write('-');
      b.write(d[i]);
    }
    return b.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final allDigits = newValue.text.replaceAll(RegExp(r'\D'), '');
    var local = localDigits(newValue.text);

    // Kursor: undan oldingi raqamlar soni bo'yicha yangi joyini topamiz
    final cursor = newValue.selection.isValid
        ? newValue.selection.baseOffset.clamp(0, newValue.text.length)
        : newValue.text.length;
    var digitsBefore =
        newValue.text.substring(0, cursor).replaceAll(RegExp(r'\D'), '').length;
    digitsBefore -= allDigits.length - local.length; // olib tashlangan 998
    if (digitsBefore < 0) digitsBefore = 0;
    if (digitsBefore > local.length) digitsBefore = local.length;

    // Faqat ajratuvchi belgi ("(", ")", "-", " ") o'chirilgan bo'lsa —
    // undan oldingi raqamni o'chiramiz, aks holda backspace ishlamagandek tuyuladi
    final oldDigits = oldValue.text.replaceAll(RegExp(r'\D'), '');
    if (newValue.text.length < oldValue.text.length &&
        allDigits == oldDigits &&
        digitsBefore > 0) {
      local = local.substring(0, digitsBefore - 1) + local.substring(digitsBefore);
      digitsBefore -= 1;
    }

    final formatted = format(local);

    var offset = formatted.length;
    if (digitsBefore < local.length) {
      var seen = 0;
      for (var i = 0; i < formatted.length; i++) {
        if (seen == digitsBefore) {
          offset = i;
          break;
        }
        if (RegExp(r'\d').hasMatch(formatted[i])) seen++;
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
