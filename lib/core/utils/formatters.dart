import 'package:flutter/services.dart';
import 'package:shamsi_date/shamsi_date.dart';

const _persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

/// Convert ASCII digits to Persian digits.
String toPersianDigits(Object input) {
  final str = input.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final code = str.codeUnitAt(i);
    if (code >= 48 && code <= 57) {
      buffer.write(_persianDigits[code - 48]);
    } else {
      buffer.writeCharCode(code);
    }
  }
  return buffer.toString();
}

/// Convert Persian/Arabic digits back to ASCII digits for parsing.
String toEnglishDigits(String input) {
  const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  var result = input;
  for (var i = 0; i < 10; i++) {
    result = result.replaceAll(_persianDigits[i], '$i');
    result = result.replaceAll(arabicDigits[i], '$i');
  }
  return result;
}

/// Format an integer amount with thousand separators (no currency suffix).
/// Never use this for phone numbers, barcodes, or product codes.
String formatNumber(int value, {bool persianDigits = true}) {
  final isNegative = value < 0;
  final raw = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    if (i > 0 && (raw.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(raw[i]);
  }
  final formatted =
      persianDigits ? toPersianDigits(buffer.toString()) : buffer.toString();
  return isNegative ? '-$formatted' : formatted;
}

/// Format integer amount as Toman string with thousand separators.
String formatToman(int value) => '${formatNumber(value)} تومان';

/// Format DateTime as Jalali date: ۱۴۰۵/۱۰/۰۱
String formatJalaliDate(DateTime dt, {bool persianDigits = true}) {
  final j = Jalali.fromDateTime(dt);
  final y = j.year.toString();
  final m = j.month.toString().padLeft(2, '0');
  final d = j.day.toString().padLeft(2, '0');
  final raw = '$y/$m/$d';
  return persianDigits ? toPersianDigits(raw) : raw;
}

/// Format DateTime as Jalali date and time: ۱۴۰۵/۱۰/۰۱ - ۱۴:۳۰
String formatJalaliDateTime(DateTime dt, {bool persianDigits = true}) {
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  final time = persianDigits ? toPersianDigits('$hh:$mm') : '$hh:$mm';
  return '${formatJalaliDate(dt, persianDigits: persianDigits)} - $time';
}

/// Parse user input string (Persian or English digits, optional commas) to int.
int parseIntInput(String input, {int fallback = 0}) {
  final cleaned = toEnglishDigits(input).replaceAll(',', '').trim();
  return int.tryParse(cleaned) ?? fallback;
}

String paymentMethodLabel(String method) {
  switch (method) {
    case 'cash':
      return 'نقد';
    case 'card':
      return 'کارت';
    case 'credit':
      return 'نسیه';
    default:
      return method;
  }
}

String repeatTypeLabel(String repeatType) {
  switch (repeatType) {
    case 'daily':
      return 'روزانه';
    case 'weekly':
      return 'هفتگی';
    case 'monthly':
      return 'ماهانه';
    default:
      return 'بدون تکرار';
  }
}

/// Shared TextInputFormatter that adds thousand separators while typing.
/// Do NOT attach to phone numbers, barcodes, or product codes.
class ThousandSeparatorInputFormatter extends TextInputFormatter {
  final bool usePersianDigits;

  const ThousandSeparatorInputFormatter({this.usePersianDigits = false});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly =
        toEnglishDigits(newValue.text).replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final parsed = int.tryParse(digitsOnly);
    if (parsed == null) return oldValue;

    final formatted = formatNumber(parsed, persianDigits: usePersianDigits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
