import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/network/api_exception.dart';
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/core/storage/storage_keys.dart';
import 'package:trip_wallet/features/rates/data/rates_repository_impl.dart';

import '../../helpers/fake_api.dart';

void main() {
  const quotes = ['CHF', 'EUR', 'GBP', 'JPY', 'THB', 'USD'];

  RatesRepositoryImpl repositoryFor(
    RecordedApi api, [
    InMemoryKeyValueStore? store,
  ]) => RatesRepositoryImpl(
    client: api.frankfurter(),
    store: store ?? InMemoryKeyValueStore(),
  );

  test('returns the recorded rates sorted, with their date', () async {
    final repository = repositoryFor(RecordedApi());
    final latest = await repository.latest(
      base: 'EUR',
      quotes: ['USD', 'JPY', 'GBP', 'CHF', 'THB', 'EUR'],
    );
    expect(latest.base, 'EUR');
    expect(latest.date, DateTime(2026, 11, 17));
    expect(latest.rates.map((r) => r.quote), [
      'CHF',
      'GBP',
      'JPY',
      'THB',
      'USD',
    ]);
  });

  test('never asks for the base against itself', () async {
    final api = RecordedApi();
    await repositoryFor(api).latest(base: 'USD', quotes: quotes);
    expect(
      api.requests.single.queryParameters['quotes'],
      'CHF,EUR,GBP,JPY,THB',
    );
  });

  test('refuses a request with nothing to compare', () async {
    final repository = repositoryFor(RecordedApi());
    await expectLater(
      repository.latest(base: 'EUR', quotes: ['EUR']),
      throwsA(isA<FormatApiException>()),
    );
  });

  test('passes API failures on', () async {
    final repository = repositoryFor(RecordedApi(failWith: 503));
    await expectLater(
      repository.latest(base: 'EUR', quotes: ['USD']),
      throwsA(isA<ServerException>()),
    );
  });

  group('saved rates', () {
    test('has nothing saved before the first fetch', () {
      final repository = repositoryFor(RecordedApi());
      expect(repository.saved(base: 'EUR', quotes: quotes), isNull);
    });

    test('gives back the fetched rates once the API is gone', () async {
      final store = InMemoryKeyValueStore();
      final fetched = await repositoryFor(
        RecordedApi(),
        store,
      ).latest(base: 'EUR', quotes: quotes);

      // A new repository on the same store, as after an app restart.
      final offline = RecordedApi()..offline = true;
      final saved = repositoryFor(
        offline,
        store,
      ).saved(base: 'EUR', quotes: quotes);
      expect(saved, fetched);
      expect(offline.requests, isEmpty);
    });

    test('keeps rates per base and only returns the asked quotes', () async {
      final store = InMemoryKeyValueStore();
      final repository = repositoryFor(RecordedApi(), store);
      await repository.latest(base: 'EUR', quotes: quotes);
      await repository.latest(base: 'USD', quotes: quotes);

      final eur = repository.saved(base: 'EUR', quotes: ['JPY', 'USD', 'AUD']);
      expect(eur!.base, 'EUR');
      expect(eur.rates.map((r) => r.quote), ['JPY', 'USD']);
      expect(eur.date, DateTime(2026, 11, 17));

      final usd = repository.saved(base: 'USD', quotes: quotes);
      expect(usd!.rates.map((r) => r.quote), ['CHF', 'EUR', 'GBP', 'JPY', 'THB']);

      expect(repository.saved(base: 'GBP', quotes: quotes), isNull);
      expect(repository.saved(base: 'EUR', quotes: ['AUD']), isNull);
    });

    test('ignores a saved value it cannot read', () {
      final store = InMemoryKeyValueStore({StorageKeys.rates: 'not json'});
      final repository = repositoryFor(RecordedApi(), store);
      expect(repository.saved(base: 'EUR', quotes: quotes), isNull);
    });
  });
}
