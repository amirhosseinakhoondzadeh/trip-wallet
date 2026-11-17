import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/network/frankfurter_client.dart';
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/features/currencies/data/builtin_currencies.dart';
import 'package:trip_wallet/features/currencies/data/currencies_repository_impl.dart';
import 'package:trip_wallet/features/currencies/presentation/cubit/currencies_cubit.dart';

import '../../helpers/fake_api.dart';

void main() {
  CurrencyDto row(String code, String type, String? end) => CurrencyDto(
    code: code,
    name: code,
    symbol: code,
    type: type,
    endDate: end,
  );

  test('keeps national currencies that are still published', () {
    final kept = CurrenciesRepositoryImpl.selectActiveFiat([
      row('USD', 'currency', '2026-11-17'),
      row('BTC', 'crypto', '2026-11-17'),
      row('HRK', 'currency', '2022-12-30'),
      row('ANG', 'currency', '2026-11-13'),
      row('AED', 'currency', '2026-11-17'),
    ]);
    expect(kept.map((c) => c.code), ['AED', 'ANG', 'USD']);
  });

  test('serves the built-in list until the first fetch', () {
    final repository = CurrenciesRepositoryImpl(
      client: RecordedApi().frankfurter(),
      store: InMemoryKeyValueStore(),
    );
    expect(repository.current(), builtinCurrencies);
  });

  test('stores the fetched list for the next launch', () async {
    final store = InMemoryKeyValueStore();
    final repository = CurrenciesRepositoryImpl(
      client: RecordedApi().frankfurter(),
      store: store,
    );
    final fetched = await repository.refresh();
    expect(fetched.length, greaterThan(100));
    expect(fetched.any((c) => c.code == 'BTC'), isFalse);

    final again = CurrenciesRepositoryImpl(
      client: (RecordedApi()..offline = true).frankfurter(),
      store: store,
    );
    expect(again.current(), fetched);
  });

  blocTest<CurrenciesCubit, CurrenciesState>(
    'keeps its list when a refresh fails',
    build: () => CurrenciesCubit(
      CurrenciesRepositoryImpl(
        client: (RecordedApi()..offline = true).frankfurter(),
        store: InMemoryKeyValueStore(),
      ),
    ),
    act: (cubit) => cubit.refresh(),
    expect: () => [
      const CurrenciesState(currencies: builtinCurrencies, refreshing: true),
      const CurrenciesState(currencies: builtinCurrencies),
    ],
  );

  test('finds a currency by code', () {
    const state = CurrenciesState(currencies: builtinCurrencies);
    expect(state.byCode('JPY')?.name, 'Japanese Yen');
    expect(state.byCode('XXX'), isNull);
  });
}
