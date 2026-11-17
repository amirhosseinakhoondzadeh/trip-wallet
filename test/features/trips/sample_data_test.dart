import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/core/storage/storage_keys.dart';
import 'package:trip_wallet/features/expenses/data/expense_json.dart';
import 'package:trip_wallet/core/storage/json_list_store.dart';

import '../../helpers/test_app.dart';

void main() {
  test('fills the store on the first launch only', () async {
    final store = InMemoryKeyValueStore();
    final samples = sampleDataFor(store);

    expect(await samples.seedIfFirstLaunch(), isTrue);
    await store.setString(StorageKeys.trips, '[]');
    expect(await samples.seedIfFirstLaunch(), isFalse);
    expect(store.getString(StorageKeys.trips), '[]');
  });

  test('restore replaces what is stored', () async {
    final store = InMemoryKeyValueStore({StorageKeys.trips: '[]'});
    await sampleDataFor(store).restore();
    expect(store.getString(StorageKeys.trips), contains('Tokyo and Kyoto'));
  });

  test('every example expense lies inside its trip and parses', () async {
    final store = InMemoryKeyValueStore();
    await sampleDataFor(store).restore();
    final trips = {
      for (final json in JsonListStore(store, StorageKeys.trips).read())
        json['id']: json,
    };
    final expenses = JsonListStore(
      store,
      StorageKeys.expenses,
    ).read().map(ExpenseJson.fromJson).toList();
    expect(expenses, hasLength(35));
    for (final expense in expenses) {
      final trip = trips[expense.tripId]!;
      final date = expense.date;
      expect(
        !date.isBefore(DateTime.parse(trip['start_date'] as String)) &&
            !date.isAfter(DateTime.parse(trip['end_date'] as String)),
        isTrue,
        reason: expense.id,
      );
      expect(expense.amount.minorUnits, greaterThan(0));
    }
  });
}
