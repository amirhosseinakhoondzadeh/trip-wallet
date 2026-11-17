import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/network/api_exception.dart';
import 'package:trip_wallet/features/rates/data/rates_repository_impl.dart';

import '../../helpers/fake_api.dart';

void main() {
  test('returns the recorded rates sorted, with their date', () async {
    final repository = RatesRepositoryImpl(RecordedApi().frankfurter());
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
    await RatesRepositoryImpl(
      api.frankfurter(),
    ).latest(base: 'USD', quotes: ['CHF', 'EUR', 'GBP', 'JPY', 'THB', 'USD']);
    expect(
      api.requests.single.queryParameters['quotes'],
      'CHF,EUR,GBP,JPY,THB',
    );
  });

  test('refuses a request with nothing to compare', () async {
    final repository = RatesRepositoryImpl(RecordedApi().frankfurter());
    await expectLater(
      repository.latest(base: 'EUR', quotes: ['EUR']),
      throwsA(isA<FormatApiException>()),
    );
  });

  test('passes API failures on', () async {
    final repository = RatesRepositoryImpl(
      RecordedApi(failWith: 503).frankfurter(),
    );
    await expectLater(
      repository.latest(base: 'EUR', quotes: ['USD']),
      throwsA(isA<ServerException>()),
    );
  });
}
