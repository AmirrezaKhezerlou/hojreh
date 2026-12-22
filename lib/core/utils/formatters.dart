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

/// Format an integer amount with thousand separators and Persian digits.
String formatNumber(int value) {
  final isNegative = value < 0;
  final raw = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    if (i > 0 && (raw.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(raw[i]);
  }
  final formatted = toPersianDigits(buffer.toString());
  return isNegative ? '-$formatted' : formatted;
}

/// Format integer amount as Toman string.
String formatToman(int value) => '${formatNumber(value)} تومان';

/// Format DateTime as Jalali date: ۱۴۰۵/۱۰/۰۱
String formatJalaliDate(DateTime dt) {
  final j = Jalali.fromDateTime(dt);
  final y = j.year.toString();
  final m = j.month.toString().padLeft(2, '0');
  final d = j.day.toString().padLeft(2, '0');
  return toPersianDigits('$y/$m/$d');
}

/// Format DateTime as Jalali date and time: ۱۴۰۵/۱۰/۰۱ - ۱۴:۳۰
String formatJalaliDateTime(DateTime dt) {
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${formatJalaliDate(dt)} - ${toPersianDigits('$hh:$mm')}';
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
