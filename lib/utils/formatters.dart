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

  /// Returns Saturday-first weekday column index (`0` = Saturday .. `6` = Friday).
  static int saturdayFirstColumnIndex(int dartWeekday) =>
      (dartWeekday + 1) % 7;

  /// Returns total calendar days in [year]/[month].
  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  /// Returns every calendar date (`1..daysInMonth`) in [anchor]'s month.
  static List<DateTime> monthDates(DateTime anchor) {
    final totalDays = daysInMonth(anchor.year, anchor.month);
    return List<DateTime>.generate(
      totalDays,
      (i) => DateTime(anchor.year, anchor.month, i + 1),
    );
  }

  /// Formats [date] in Bengali or English month name + localized year (e.g. `ডিসেম্বর ২০২৬` / `December 2026`).
  static String formatMonthYear(
    DateTime date,
    bool useBengali, {
    bool english = false,
  }) {
    return '${monthName(date.month, english: english)} ${localizeDigits(date.year.toString(), useBengali)}';
  }

  /// Formats a compact integer for tight heatmap cells (e.g. `১৪৪`, `১.২k`).
  static String formatCompactCount(int value, bool useBengali) {
    if (value < 1000) return formatInt(value, useBengali);
    if (value < 100000) return '${formatAverage(value / 1000, useBengali)}k';
    return '${formatInt(value ~/ 1000, useBengali)}k';
  }

  /// Formats an RFC-4180 CSV field, quoting and escaping double quotes when needed.
  static String escapeCsvField(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  /// Returns month name (`1..12`) in Bengali or English.
  static String monthName(int month, {bool english = false}) {
    if (english) {
      switch (month) {
        case DateTime.january:
          return 'January';
        case DateTime.february:
          return 'February';
        case DateTime.march:
          return 'March';
        case DateTime.april:
          return 'April';
        case DateTime.may:
          return 'May';
        case DateTime.june:
          return 'June';
        case DateTime.july:
          return 'July';
        case DateTime.august:
          return 'August';
        case DateTime.september:
          return 'September';
        case DateTime.october:
          return 'October';
        case DateTime.november:
          return 'November';
        case DateTime.december:
          return 'December';
        default:
          return '';
      }
    }
    return monthNameBn(month);
  }

  /// Returns Bengali month name for `1..12`.
  static String monthNameBn(int month) {
    switch (month) {
      case DateTime.january:
        return 'জানুয়ারি';
      case DateTime.february:
        return 'ফেব্রুয়ারি';
      case DateTime.march:
        return 'মার্চ';
      case DateTime.april:
        return 'এপ্রিল';
      case DateTime.may:
        return 'মে';
      case DateTime.june:
        return 'জুন';
      case DateTime.july:
        return 'জুলাই';
      case DateTime.august:
        return 'আগস্ট';
      case DateTime.september:
        return 'সেপ্টেম্বর';
      case DateTime.october:
        return 'অক্টোবর';
      case DateTime.november:
        return 'নভেম্বর';
      case DateTime.december:
        return 'ডিসেম্বর';
      default:
        return '';
    }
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

  /// Returns short weekday name in Bengali (`শনি` .. `শুক্র`) or English (`Sat` .. `Fri`).
  static String weekdayShort(int dartWeekday, {bool english = false}) {
    if (english) {
      switch (dartWeekday) {
        case DateTime.saturday:
          return 'Sat';
        case DateTime.sunday:
          return 'Sun';
        case DateTime.monday:
          return 'Mon';
        case DateTime.tuesday:
          return 'Tue';
        case DateTime.wednesday:
          return 'Wed';
        case DateTime.thursday:
          return 'Thu';
        case DateTime.friday:
          return 'Fri';
        default:
          return '';
      }
    }
    return weekdayShortBn(dartWeekday);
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

  /// Formats 24-hour [hour]:[minute] in natural Bengali or 12-hour AM/PM text.
  static String formatTime(
    int hour,
    int minute,
    bool useBengali, {
    bool english = false,
  }) {
    final h = hour.clamp(0, 23);
    final m = minute.clamp(0, 59);
    final h12 = (h % 12 == 0) ? 12 : (h % 12);
    final minStr = m.toString().padLeft(2, '0');

    if (english || !useBengali) {
      final period = h < 12 ? 'AM' : 'PM';
      return localizeDigits('$h12:$minStr $period', useBengali);
    }

    final String periodBn;
    if (h < 4) {
      periodBn = 'রাত';
    } else if (h < 6) {
      periodBn = 'ভোর';
    } else if (h < 12) {
      periodBn = 'সকাল';
    } else if (h < 16) {
      periodBn = 'দুপুর';
    } else if (h < 18) {
      periodBn = 'বিকেল';
    } else if (h < 20) {
      periodBn = 'সন্ধ্যা';
    } else {
      periodBn = 'রাত';
    }
    return localizeDigits('$periodBn $h12:$minStr', true);
  }

  /// Formats a Saturday-first list of weekday numbers as `প্রতিদিন`/`Daily` or short days.
  static String formatRepeatDays(
    List<int> repeatDays, {
    bool english = false,
  }) {
    final unique = repeatDays.where((d) => d >= 1 && d <= 7).toSet();
    if (unique.isEmpty || unique.length >= 7) {
      return english ? 'Daily' : 'প্রতিদিন';
    }
    const order = [
      DateTime.saturday,
      DateTime.sunday,
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    ];
    return [
      for (final d in order)
        if (unique.contains(d)) weekdayShort(d, english: english),
    ].join(', ');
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
