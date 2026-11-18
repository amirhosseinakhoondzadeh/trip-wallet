import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/money.dart';
import 'package:trip_wallet/core/network/api_exception.dart';
import 'package:trip_wallet/features/expenses/domain/expense.dart';
import 'package:trip_wallet/features/expenses/domain/expense_category.dart';
import 'package:trip_wallet/features/rates/data/historical_rates_repository_impl.dart';
import 'package:trip_wallet/features/rates/domain/dated_rate.dart';
import 'package:trip_wallet/features/rates/domain/historical_rates_repository.dart';
import 'package:trip_wallet/features/trips/domain/trip_cost.dart';
import 'package:trip_wallet/features/trips/domain/trip_cost_calculator.dart';

import '../../helpers/dated_api.dart';

class _FakeRates implements HistoricalRatesRepository {
  _FakeRates(this.answer);

  final Future<DatedRate?> Function(String base, String quote, DateTime date)
  answer;
  final calls = <(String, String, DateTime)>[];

  @override
  Future<DatedRate?> rateOn({
    required String base,
    required String quote,
    required DateTime date,
  }) {
    calls.add((base, quote, date));
    return answer(base, quote, date);
  }
}

Expense expense(int minor, String currency, DateTime date, [String id = 'x']) =>
    Expense(
      id: '$id-${date.day}-$minor',
      tripId: 't',
      title: 'e',
      amount: Money(minor, currency),
      date: date,
      category: ExpenseCategory.values.first,
    );

void main() {
  final oct3 = DateTime(2026, 10, 3);
  final oct4 = DateTime(2026, 10, 4);

  test('rounds only the final sum, once', () async {
    // Each 0.4 cent rounds to 0 on its own; together they are 1.2 cents.
    final rates = _FakeRates(
      (b, q, d) async => DatedRate(rate: 0.004, date: d),
    );
    final cost = await TripCostCalculator(rates).total([
      expense(100, 'USD', oct3),
      expense(100, 'USD', oct4),
      expense(100, 'USD', DateTime(2026, 10, 5)),
    ], 'EUR');
    expect(cost.total, const Money(1, 'EUR'));
  });

  test('rounds to the home currency unit', () async {
    final small = await TripCostCalculator(
      _FakeRates((b, q, d) async => DatedRate(rate: 0.0067, date: d)),
    ).total([expense(1000, 'USD', oct3)], 'JPY');
    // 10.00 USD * 0.0067 = 0.067 JPY.
    expect(small.total, const Money(0, 'JPY'));

    final big = await TripCostCalculator(
      _FakeRates((b, q, d) async => DatedRate(rate: 150.5, date: d)),
    ).total([expense(1000, 'USD', oct3), expense(1, 'GBP', oct3)], 'JPY');
    // 10.00 * 150.5 = 1505 and 0.01 * 150.5 = 1.505, together 1506.505.
    expect(big.total, const Money(1507, 'JPY'));
  });

  test('uses the rate and date the API answers with', () async {
    final rates = _FakeRates(
      (b, q, d) async =>
          DatedRate(rate: d == oct4 ? 0.5 : 0.25, date: DateTime(2026, 10, 2)),
    );
    final cost = await TripCostCalculator(rates)
        .total([expense(1000, 'USD', oct3), expense(1000, 'USD', oct4)], 'EUR');
    expect(rates.calls.map((c) => c.$3).toSet(), {oct3, oct4});
    expect(cost.total, const Money(750, 'EUR'));
    expect(cost.expenses.map((e) => e.rateDate), [
      DateTime(2026, 10, 2),
      DateTime(2026, 10, 2),
    ]);
  });

  test('asks once for each currency and day, never for the home one', () async {
    final rates = _FakeRates((b, q, d) async => DatedRate(rate: 2, date: d));
    final cost = await TripCostCalculator(rates).total([
      expense(100, 'USD', oct3, 'a'),
      expense(300, 'USD', oct3, 'b'),
      expense(500, 'EUR', oct3),
    ], 'EUR');
    expect(rates.calls, hasLength(1));
    expect(cost.total, const Money(1300, 'EUR'));
  });

  test('has no total when a rate is missing', () async {
    final rates = _FakeRates(
      (b, q, d) async => b == 'THB' ? null : DatedRate(rate: 1, date: d),
    );
    await expectLater(
      TripCostCalculator(rates)
          .total([expense(100, 'USD', oct3), expense(100, 'THB', oct3)], 'EUR'),
      throwsA(isA<MissingRateException>()),
    );
  });

  test('has no total when one request fails', () async {
    final rates = _FakeRates(
      (b, q, d) async => d == oct4
          ? throw const NetworkException('down')
          : DatedRate(rate: 1, date: d),
    );
    await expectLater(
      TripCostCalculator(rates)
          .total([expense(100, 'USD', oct3), expense(100, 'USD', oct4)], 'EUR'),
      throwsA(isA<NetworkException>()),
    );
  });

  test('no expenses add up to zero without a request', () async {
    final rates = _FakeRates((b, q, d) async => null);
    final cost = await TripCostCalculator(rates).total([], 'EUR');
    expect(cost.total, const Money(0, 'EUR'));
    expect(rates.calls, isEmpty);
  });

  group('HistoricalRatesRepositoryImpl', () {
    test('asks for the expense date and keeps the date it reports', () async {
      final api = DatedApi(
        rates: {'USD': 0.9},
        reportedDate: (_) => '2026-10-02',
      );
      final repository = HistoricalRatesRepositoryImpl(api.frankfurter());
      final rate = await repository.rateOn(
        base: 'USD',
        quote: 'EUR',
        date: DateTime(2026, 10, 3),
      );
      expect(rate, DatedRate(rate: 0.9, date: DateTime(2026, 10, 2)));
      expect(api.requests.single.queryParameters, {
        'date': '2026-10-03',
        'base': 'USD',
        'quotes': 'EUR',
      });
    });

    test('is null when the API has no rate for the currency', () async {
      final api = DatedApi(rates: {});
      final repository = HistoricalRatesRepositoryImpl(api.frankfurter());
      expect(
        await repository.rateOn(base: 'XXX', quote: 'EUR', date: oct3),
        isNull,
      );
    });

    test('throws when the request fails', () async {
      final api = DatedApi(rates: {'USD': 1})..offline = true;
      final repository = HistoricalRatesRepositoryImpl(api.frankfurter());
      await expectLater(
        repository.rateOn(base: 'USD', quote: 'EUR', date: oct3),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}
