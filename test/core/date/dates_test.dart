import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/date/dates.dart';

void main() {
  group('Dates', () {
    test('writes calendar dates as year, month and day of month', () {
      // Day of month, not day of year: 17 November is "17", not "321".
      expect(Dates.toIso(DateTime(2026, 11, 17)), '2026-11-17');
      expect(Dates.toIso(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
    });

    test('reads calendar dates back', () {
      expect(Dates.parseIso('2026-10-03'), DateTime(2026, 10, 3));
      expect(() => Dates.parseIso('2026/10/03'), throwsFormatException);
    });

    test('drops the time of day', () {
      expect(
        Dates.dateOnly(DateTime(2026, 10, 3, 18, 30)),
        DateTime(2026, 10, 3),
      );
    });

    test('formats single days', () {
      expect(Dates.day(DateTime(2026, 10, 3)), 'Sat, 3 Oct');
      expect(Dates.full(DateTime(2026, 10, 3)), '3 Oct 2026');
    });

    test('formats ranges inside a month, across months and across years', () {
      expect(
        Dates.range(DateTime(2026, 10, 3), DateTime(2026, 10, 12)),
        '3 to 12 Oct 2026',
      );
      expect(
        Dates.range(DateTime(2026, 9, 28), DateTime(2026, 10, 3)),
        '28 Sep to 3 Oct 2026',
      );
      expect(
        Dates.range(DateTime(2026, 12, 28), DateTime(2027, 1, 4)),
        '28 Dec 2026 to 4 Jan 2027',
      );
      expect(
        Dates.range(DateTime(2026, 10, 3), DateTime(2026, 10, 3)),
        '3 Oct 2026',
      );
    });

    test('counts days with both ends included, across a clock change', () {
      expect(
        Dates.daysInclusive(DateTime(2026, 10, 3), DateTime(2026, 10, 12)),
        10,
      );
      // Clocks go back in Europe on 25 October 2026.
      expect(
        Dates.daysInclusive(DateTime(2026, 10, 24), DateTime(2026, 10, 26)),
        3,
      );
      expect(
        Dates.daysInclusive(DateTime(2026, 10, 3), DateTime(2026, 10, 3)),
        1,
      );
    });

    test('compares calendar days', () {
      expect(
        Dates.isSameDay(DateTime(2026, 10, 3, 1), DateTime(2026, 10, 3, 23)),
        isTrue,
      );
      expect(
        Dates.isSameDay(DateTime(2026, 10, 3), DateTime(2026, 10, 4)),
        isFalse,
      );
    });
  });
}
