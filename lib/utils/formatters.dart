import 'package:flutter/services.dart';

/// Utilities for Bengali/Latin numeral conversion and Saturday-Friday date calculations.
class ZikrFormatters {
  static const List<String> _bnDigits = [
    '০',
    '১',
    '২',
    '৩',
    '৪',
    '৫',
    '৬',
    '৭',
    '৮',
    '৯',
  ];

  /// Converts ASCII digits in [input] to Bengali digits when [useBengali] is true.
  static String localizeDigits(String input, bool useBengali) {
    if (!useBengali) return input;
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        buffer.write(_bnDigits[code - 48]);
      } else {
        buffer.writeCharCode(code);
      }
    }
    return buffer.toString();
  }

  /// Converts Bengali digits (`০`–`৯`) in [input] to ASCII digits (`0`–`9`).
  static String normalizeDigits(String input) {
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code >= 0x09E6 && code <= 0x09EF) {
        buffer.writeCharCode(48 + (code - 0x09E6));
      } else {
        buffer.writeCharCode(code);
      }
    }
    return buffer.toString();
  }

  /// Parses an integer accepting both Bengali (`০`–`৯`) and English (`0`–`9`) digits.
  static int? parseInt(String input) {
    final cleaned = normalizeDigits(input.trim());
    if (cleaned.isEmpty) return null;
    return int.tryParse(cleaned);
  }

  /// Formats an integer with localized digits.
  static String formatInt(int value, bool useBengali) {
    return localizeDigits(value.toString(), useBengali);
  }

  /// Formats a decimal average: strips `.0` if whole, otherwise keeps 1 decimal place.
  static String formatAverage(double value, bool useBengali) {
    final roundedOneDecimal = (value * 10).round() / 10;
    final raw = (roundedOneDecimal - roundedOneDecimal.roundToDouble()).abs() < 0.001
        ? roundedOneDecimal.round().toString()
        : roundedOneDecimal.toStringAsFixed(1);
    return localizeDigits(raw, useBengali);
  }

  /// Formats local date as `YYYY-MM-DD`.
  static String dateKey(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Parses `YYYY-MM-DD` into a local [DateTime]. Returns null if malformed.
  static DateTime? parseDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// Returns local midnight for [date].
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Returns the Saturday starting the week containing [date] (`WEEK_START = 6`).
  static DateTime weekStartSaturday(DateTime date) {
    final d = dateOnly(date);
    // Dart weekday: Mon=1 .. Fri=5, Sat=6, Sun=7.
    final daysSinceSaturday = d.weekday == DateTime.saturday
        ? 0
        : (d.weekday == DateTime.sunday ? 1 : d.weekday + 1);
    return d.subtract(Duration(days: daysSinceSaturday));
  }

  /// Returns the 7 dates from Saturday through Friday for the week of [anchor].
  static List<DateTime> weekDates(DateTime anchor) {
    final start = weekStartSaturday(anchor);
    return List<DateTime>.generate(7, (i) => start.add(Duration(days: i)));
  }

  /// Formats `d/m` (e.g. `২৬/১২`).
  static String formatDayMonth(DateTime date, bool useBengali) {
    return localizeDigits('${date.day}/${date.month}', useBengali);
  }

  /// Formats week range header `d/m – d/m`.
  static String formatWeekRange(DateTime anchor, bool useBengali) {
    final days = weekDates(anchor);
    return '${formatDayMonth(days.first, useBengali)} – ${formatDayMonth(days.last, useBengali)}';
  }

  /// Returns short Bengali weekday name (`শনি` .. `শুক্র`).
  static String weekdayShortBn(int dartWeekday) {
    switch (dartWeekday) {
      case DateTime.saturday:
        return 'শনি';
      case DateTime.sunday:
        return 'রবি';
      case DateTime.monday:
        return 'সোম';
      case DateTime.tuesday:
        return 'মঙ্গল';
      case DateTime.wednesday:
        return 'বুধ';
      case DateTime.thursday:
        return 'বৃহঃ';
      case DateTime.friday:
        return 'শুক্র';
      default:
        return '';
    }
  }
}

/// Input formatter accepting both Bengali (`০`–`৯`) and English (`0`–`9`) digits.
///
/// When [useBengaliDigits] is true, ASCII digits typed on a numeric keypad are
/// rendered immediately as Bengali digits while preserving selection offsets.
class ZikrDigitInputFormatter extends TextInputFormatter {
  ZikrDigitInputFormatter({required this.useBengaliDigits});

  final bool useBengaliDigits;

  static final TextInputFormatter _allowDigits =
      FilteringTextInputFormatter.allow(RegExp(r'[0-9\u09E6-\u09EF]'));

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final filtered = _allowDigits.formatEditUpdate(oldValue, newValue);
    if (!useBengaliDigits) return filtered;

    final localized = ZikrFormatters.localizeDigits(filtered.text, true);
    if (localized == filtered.text) return filtered;
    return filtered.copyWith(text: localized);
  }
}
