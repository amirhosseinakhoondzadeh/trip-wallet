import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/money.dart';
import 'package:trip_wallet/core/network/api_exception.dart';
import 'package:trip_wallet/features/expenses/domain/expense.dart';
import 'package:trip_wallet/features/expenses/domain/expense_category.dart';
import 'package:trip_wallet/features/rates/domain/latest_rates.dart';
import 'package:trip_wallet/features/rates/domain/rates_repository.dart';
import 'package:trip_wallet/features/trips/domain/trip_cost_calculator.dart';
import 'package:trip_wallet/features/trips/presentation/cubit/trip_cost_cubit.dart';

/// Rates by currency to the quote asked for; a missing entry answers with an
/// empty rate list, an entry that is an exception is thrown.
class _FakeRates implements RatesRepository {
  _FakeRates(this.rates);

  final Map<String, Object> rates;
  final List<String> asked = [];
  Completer<void>? gate;

  @override
  Future<LatestRates> latest({
    required String base,
    required List<String> quotes,
  }) async {
    asked.add('$base>${quotes.join(',')}');
    await gate?.future;
    final answer = rates[base];
    if (answer is Exception) throw answer;
    return LatestRates(
      base: base,
      date: DateTime(2026, 11, 17),
      rates: [
        if (answer is double) ExchangeRate(quote: quotes.first, rate: answer),
      ],
    );
  }
}

Expense _expense(String id, int minor, String currency) => Expense(
  id: id,
  tripId: 't',
  title: id,
  amount: Money(minor, currency),
  date: DateTime(2026, 11, 1),
  category: ExpenseCategory.values.first,
);

void main() {
  group('TripCostCalculator', () {
    test('rounds only the final figure, once', () async {
      // Rounded one by one the ten 1 yen expenses would be 1 cent each and
      // the total 74 cents; the unrounded sum is 0.704 EUR.
      final calculator = TripCostCalculator(_FakeRates({'JPY': 0.0064}));
      final total = await calculator.total(
        expenses: [
          for (var i = 0; i < 10; i++) _expense('e$i', 1, 'JPY'),
          _expense('big', 100, 'JPY'),
        ],
        homeCurrency: 'EUR',
      );
      expect(total, const Money(70, 'EUR'));
    });

    test('rounds to the smallest unit of the home currency', () async {
      final calculator = TripCostCalculator(_FakeRates({'EUR': 163.456}));
      final total = await calculator.total(
        expenses: [_expense('a', 1000, 'EUR'), _expense('b', 1, 'EUR')],
        homeCurrency: 'JPY',
      );
      // 10.01 EUR * 163.456 = 1636.20... yen
      expect(total, const Money(1636, 'JPY'));
    });

    test('expenses in the home currency need no rate', () async {
      final rates = _FakeRates({});
      final total = await TripCostCalculator(rates).total(
        expenses: [_expense('a', 1250, 'EUR'), _expense('b', 50, 'EUR')],
        homeCurrency: 'EUR',
      );
      expect(total, const Money(1300, 'EUR'));
      expect(rates.asked, isEmpty);
    });

    test('asks once per foreign currency', () async {
      final rates = _FakeRates({'USD': 0.9, 'JPY': 0.0064});
      await TripCostCalculator(rates).total(
        expenses: [
          _expense('a', 100, 'USD'),
          _expense('b', 100, 'USD'),
          _expense('c', 100, 'JPY'),
          _expense('d', 100, 'EUR'),
        ],
        homeCurrency: 'EUR',
      );
      expect(rates.asked, unorderedEquals(['USD>EUR', 'JPY>EUR']));
    });

    test('no figure when the API has no rate for a currency', () async {
      final calculator = TripCostCalculator(_FakeRates({'USD': 0.9}));
      final total = await calculator.total(
        expenses: [_expense('a', 100, 'USD'), _expense('b', 100, 'XXX')],
        homeCurrency: 'EUR',
      );
      expect(total, isNull);
    });

    test('no figure when a request fails', () async {
      final calculator = TripCostCalculator(
        _FakeRates({'USD': 0.9, 'JPY': const NetworkException('offline')}),
      );
      final total = await calculator.total(
        expenses: [_expense('a', 100, 'USD'), _expense('b', 100, 'JPY')],
        homeCurrency: 'EUR',
      );
      expect(total, isNull);
    });

    test('no figure for a rate that makes no sense', () async {
      final calculator = TripCostCalculator(_FakeRates({'USD': 0.0}));
      final total = await calculator.total(
        expenses: [_expense('a', 100, 'USD')],
        homeCurrency: 'EUR',
      );
      expect(total, isNull);
    });
  });

  group('TripCostCubit', () {
    final expenses = [_expense('a', 1000, 'USD')];

    test('loads, and ignores the same inputs again', () async {
      final rates = _FakeRates({'USD': 0.9});
      final cubit = TripCostCubit(TripCostCalculator(rates));
      cubit.update(expenses: expenses, home: 'EUR');
      await pumpEventQueue();
      expect(cubit.state.total, const Money(900, 'EUR'));

      cubit.update(expenses: [...expenses], home: 'EUR');
      await pumpEventQueue();
      expect(rates.asked, hasLength(1));
      await cubit.close();
    });

    test('a failed figure loads again when the app is resumed', () async {
      final rates = _FakeRates({'USD': const NetworkException('offline')});
      final cubit = TripCostCubit(TripCostCalculator(rates));
      cubit.update(expenses: expenses, home: 'EUR');
      await pumpEventQueue();
      expect(cubit.state.status, TripCostStatus.failure);
      expect(cubit.state.total, isNull);

      rates.rates['USD'] = 0.9;
      cubit.appResumed();
      await pumpEventQueue();
      expect(cubit.state.total, const Money(900, 'EUR'));
      expect(rates.asked, hasLength(2));
      await cubit.close();
    });

    test('a figure on screen is not loaded again on resume', () async {
      final rates = _FakeRates({'USD': 0.9});
      final cubit = TripCostCubit(TripCostCalculator(rates));
      cubit.update(expenses: expenses, home: 'EUR');
      await pumpEventQueue();

      cubit.appResumed();
      await pumpEventQueue();
      expect(rates.asked, hasLength(1));
      expect(cubit.state.total, const Money(900, 'EUR'));
      await cubit.close();
    });

    test('resuming while a load runs does not start another', () async {
      final rates = _FakeRates({'USD': 0.9})..gate = Completer();
      final cubit = TripCostCubit(TripCostCalculator(rates));
      cubit.update(expenses: expenses, home: 'EUR');
      cubit.appResumed();
      rates.gate!.complete();
      await pumpEventQueue();
      expect(rates.asked, hasLength(1));
      await cubit.close();
    });

    test('an answer for older inputs is dropped', () async {
      final rates = _FakeRates({'USD': 0.9})..gate = Completer();
      final cubit = TripCostCubit(TripCostCalculator(rates));
      cubit.update(expenses: expenses, home: 'EUR');
      cubit.update(expenses: [_expense('a', 2000, 'USD')], home: 'EUR');
      rates.gate!.complete();
      await pumpEventQueue();
      expect(cubit.state.total, const Money(1800, 'EUR'));
      await cubit.close();
    });

    test('a trip without expenses totals zero without a request', () async {
      final rates = _FakeRates({});
      final cubit = TripCostCubit(TripCostCalculator(rates));
      cubit.update(expenses: const [], home: 'EUR');
      await pumpEventQueue();
      expect(cubit.state.total, const Money.zero('EUR'));
      expect(rates.asked, isEmpty);
      await cubit.close();
    });
  });
}
