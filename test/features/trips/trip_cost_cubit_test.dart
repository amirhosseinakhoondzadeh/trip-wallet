import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/money.dart';
import 'package:trip_wallet/core/network/api_exception.dart';
import 'package:trip_wallet/features/expenses/domain/expense.dart';
import 'package:trip_wallet/features/expenses/domain/expense_category.dart';
import 'package:trip_wallet/features/rates/domain/dated_rate.dart';
import 'package:trip_wallet/features/rates/domain/historical_rates_repository.dart';
import 'package:trip_wallet/features/trips/domain/trip_cost_calculator.dart';
import 'package:trip_wallet/features/trips/presentation/cubit/trip_cost_cubit.dart';

class _Rates implements HistoricalRatesRepository {
  int calls = 0;
  bool failing = false;
  Completer<DatedRate?>? gate;

  @override
  Future<DatedRate?> rateOn({
    required String base,
    required String quote,
    required DateTime date,
  }) async {
    calls++;
    if (gate != null) return gate!.future;
    if (failing) throw const NetworkException('down');
    return DatedRate(rate: 0.5, date: date);
  }
}

Expense usd(int minor, [int day = 3]) => Expense(
  id: 'e$minor-$day',
  tripId: 't',
  title: 'e',
  amount: Money(minor, 'USD'),
  date: DateTime(2026, 10, day),
  category: ExpenseCategory.values.first,
);

void main() {
  late _Rates rates;
  late TripCostCubit cubit;

  setUp(() {
    rates = _Rates();
    cubit = TripCostCubit(TripCostCalculator(rates));
  });
  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('loads the total', () async {
    cubit.update(expenses: [usd(1000)], home: 'EUR');
    expect(cubit.state.status, TripCostStatus.loading);
    await settle();
    expect(cubit.state.status, TripCostStatus.success);
    expect(cubit.state.total, const Money(500, 'EUR'));
  });

  test('a failure leaves no figure', () async {
    rates.failing = true;
    cubit.update(expenses: [usd(1000)], home: 'EUR');
    await settle();
    expect(cubit.state.status, TripCostStatus.failure);
    expect(cubit.state.total, isNull);
  });

  test('coming back after a failure loads again', () async {
    rates.failing = true;
    cubit.update(expenses: [usd(1000)], home: 'EUR');
    await settle();
    rates.failing = false;
    cubit.retry();
    await settle();
    expect(cubit.state.total, const Money(500, 'EUR'));
    expect(rates.calls, 2);
  });

  test('coming back with the figure on screen does not load again', () async {
    cubit.update(expenses: [usd(1000)], home: 'EUR');
    await settle();
    cubit.retry();
    await settle();
    expect(rates.calls, 1);
    expect(cubit.state.status, TripCostStatus.success);
  });

  test('coming back while loading does not start a second load', () async {
    rates.gate = Completer();
    cubit.update(expenses: [usd(1000)], home: 'EUR');
    cubit.retry();
    expect(rates.calls, 1);
  });

  test('new expenses load again, the same ones do not', () async {
    cubit.update(expenses: [usd(1000)], home: 'EUR');
    await settle();
    cubit.update(expenses: [usd(1000)], home: 'EUR');
    await settle();
    expect(rates.calls, 1);
    cubit.update(expenses: [usd(1000), usd(200, 4)], home: 'EUR');
    await settle();
    expect(rates.calls, 3);
    expect(cubit.state.total, const Money(600, 'EUR'));
  });

  test('an answer for old input is dropped', () async {
    final first = Completer<DatedRate?>();
    rates.gate = first;
    cubit.update(expenses: [usd(1000)], home: 'EUR');
    rates.gate = null;
    cubit.update(expenses: [usd(2000)], home: 'EUR');
    await settle();
    expect(cubit.state.total, const Money(1000, 'EUR'));
    first.complete(DatedRate(rate: 100, date: DateTime(2026, 10, 3)));
    await settle();
    expect(cubit.state.total, const Money(1000, 'EUR'));
  });
}
