import 'package:intl/intl.dart';

/// Calendar date helpers. Trips and expenses store plain calendar dates
/// (no time of day), written as "2026-10-03".
abstract final class Dates {
  static final DateFormat _iso = DateFormat('yyyy-MM-dd');
  static final DateFormat _day = DateFormat('EEE, d MMM');
  static final DateFormat _full = DateFormat('d MMM yyyy');
  static final DateFormat _dayMonth = DateFormat('d MMM');

  /// Midnight of the same calendar day, in local time.
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String toIso(DateTime value) => _iso.format(value);

  static DateTime parseIso(String value) {
    final parts = value.split('-');
    if (parts.length != 3) {
      throw FormatException('Not a calendar date', value);
    }
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// "Sat, 3 Oct".
  static String day(DateTime value) => _day.format(value);

  /// "3 Oct 2026".
  static String full(DateTime value) => _full.format(value);

  /// "3 to 12 Oct 2026", "28 Sep to 3 Oct 2026" or
  /// "28 Dec 2026 to 4 Jan 2027".
  static String range(DateTime start, DateTime end) {
    if (start.year != end.year) return '${full(start)} to ${full(end)}';
    if (start.month != end.month) {
      return '${_dayMonth.format(start)} to ${full(end)}';
    }
    if (start.day == end.day) return full(start);
    return '${start.day} to ${full(end)}';
  }

  /// Number of calendar days from [start] to [end], both included.
  static int daysInclusive(DateTime start, DateTime end) {
    final from = DateTime.utc(start.year, start.month, start.day);
    final to = DateTime.utc(end.year, end.month, end.day);
    return to.difference(from).inDays + 1;
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
