import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/money.dart';
import 'package:trip_wallet/features/expenses/domain/expense.dart';
import 'package:trip_wallet/features/expenses/domain/expense_category.dart';
import 'package:trip_wallet/features/rates/data/rates_repository_impl.dart';
import 'package:trip_wallet/features/rates/domain/latest_rates.dart';
import 'package:trip_wallet/features/trips/domain/trip_cost_calculator.dart';

import '../../helpers/dated_rates_api.dart';

Expense expense(String id, int minor, String currency, DateTime date) {
  return Expense(
    id: id,
    tripId: 't',
    title: id,
    amount: Money(minor, currency),
    date: date,
    category: ExpenseCategory.values.first,
  );
}

void main() {
  // 2026-11-13 is a Friday, 2026-11-14 a Saturday.
  final friday = DateTime(2026, 11, 13);
  final saturday = DateTime(2026, 11, 14);
  final monday = DateTime(2026, 11, 16);

  DatedRatesApi api() => DatedRatesApi({
    'USD>EUR': {'2026-11-13': 0.9, '2026-11-16': 0.8},
    'JPY>EUR': {'2026-11-13': 0.0057, '2026-11-16': 0.0058},
  });

  TripCostCalculator calculatorFor(DatedRatesApi api) =>
      TripCostCalculator(RatesRepositoryImpl(api.frankfurter()));

  test('converts each expense at the rate of its own day', () async {
    final recorded = api();
    final total = await calculatorFor(recorded).total(
      homeCurrency: 'EUR',
      expenses: [
        expense('a', 1000, 'USD', friday), // 10.00 * 0.9 = 9.00
        expense('b', 1000, 'USD', monday), // 10.00 * 0.8 = 8.00
      ],
    );
    expect(total, const Money(1700, 'EUR'));
    final dates = recorded.requests.map((u) => u.queryParameters['date']);
    expect(dates, unorderedEquals(['2026-11-13', '2026-11-16']));
    expect(
      recorded.requests.every(
        (u) =>
            u.queryParameters['base'] == 'USD' &&
            u.queryParameters['quotes'] == 'EUR',
      ),
      isTrue,
    );
  });

  test('uses the earlier rate the API answers with, and its date', () async {
    final calculator = calculatorFor(api());
    final total = await calculator.total(
      homeCurrency: 'EUR',
      expenses: [expense('sat', 1000, 'USD', saturday)],
    );
    expect(total, const Money(900, 'EUR'));
    expect(calculator.ratesUsed['sat'], DatedRate(date: friday, rate: 0.9));
  });

  test('rounds only the final sum', () async {
    final recorded = DatedRatesApi({
      'USD>EUR': {'2026-11-13': 1.004},
    });
    final total = await calculatorFor(recorded).total(
      homeCurrency: 'EUR',
      expenses: [
        expense('a', 100, 'USD', friday),
        expense('b', 100, 'USD', friday),
      ],
    );
    expect(total, const Money(201, 'EUR'));
  });

  test('home currency expenses need no rate', () async {
    final recorded = api();
    final total = await calculatorFor(recorded).total(
      homeCurrency: 'EUR',
      expenses: [
        expense('a', 1250, 'EUR', friday),
        expense('b', 1000, 'USD', friday),
      ],
    );
    expect(total, const Money(2150, 'EUR'));
    expect(recorded.requests, hasLength(1));
  });

  test('only home currency expenses make no request at all', () async {
    final recorded = api();
    final total = await calculatorFor(
      recorded,
    ).total(homeCurrency: 'EUR', expenses: [expense('a', 99, 'EUR', friday)]);
    expect(total, const Money(99, 'EUR'));
    expect(recorded.requests, isEmpty);
  });

  test('asks once for the same currency and day', () async {
    final recorded = api();
    final calculator = calculatorFor(recorded);
    final expenses = [
      expense('a', 1000, 'USD', friday),
      expense('b', 500, 'USD', friday),
    ];
    await calculator.total(homeCurrency: 'EUR', expenses: expenses);
    expect(recorded.requests, hasLength(1));
    await calculator.total(
      homeCurrency: 'EUR',
      expenses: [...expenses, expense('c', 100, 'USD', friday)],
    );
    expect(recorded.requests, hasLength(1));
  });

  test('no figure when one currency has no rate', () async {
    final total = await calculatorFor(api()).total(
      homeCurrency: 'EUR',
      expenses: [
        expense('a', 1000, 'USD', friday),
        expense('b', 1000, 'XYZ', friday),
      ],
    );
    expect(total, isNull);
  });

  test('no figure when no rate was published yet that day', () async {
    final total = await calculatorFor(api()).total(
      homeCurrency: 'EUR',
      expenses: [
        expense('a', 1000, 'USD', friday),
        expense('b', 1000, 'USD', DateTime(2020, 1, 1)),
      ],
    );
    expect(total, isNull);
  });

  test('no figure when a request fails, and it recovers on retry', () async {
    final recorded = api();
    final calculator = calculatorFor(recorded);
    final expenses = [expense('a', 1000, 'USD', friday)];

    recorded.offline = true;
    expect(
      await calculator.total(homeCurrency: 'EUR', expenses: expenses),
      isNull,
    );

    recorded.offline = false;
    expect(
      await calculator.total(homeCurrency: 'EUR', expenses: expenses),
      const Money(900, 'EUR'),
    );
  });

  test('no figure on a server error', () async {
    final recorded = api()..failWith = 503;
    final total = await calculatorFor(
      recorded,
    ).total(homeCurrency: 'EUR', expenses: [expense('a', 1000, 'USD', friday)]);
    expect(total, isNull);
  });

  test('no figure when only some of the requests fail', () async {
    // Six requests per wave: USD succeeds, the 7th (a second wave) is JPY.
    final recorded = api();
    final calculator = TripCostCalculator(
      RatesRepositoryImpl(recorded.frankfurter()),
      maxParallelRequests: 1,
    );
    final total = await calculator.total(
      homeCurrency: 'EUR',
      expenses: [
        expense('a', 1000, 'USD', friday),
        expense('b', 1000, 'GBP', friday),
        expense('c', 1000, 'JPY', friday),
      ],
    );
    expect(total, isNull);
    // It stops asking once a rate is known to be missing.
    expect(recorded.requests, hasLength(2));
  });
}
