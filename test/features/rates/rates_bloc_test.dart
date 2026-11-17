import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/money.dart';
import 'package:trip_wallet/features/rates/data/rates_repository_impl.dart';
import 'package:trip_wallet/features/rates/presentation/bloc/rates_bloc.dart';

import '../../helpers/fake_api.dart';

void main() {
  const quotes = ['CHF', 'EUR', 'GBP', 'JPY', 'THB', 'USD'];
  late RecordedApi api;

  setUp(() => api = RecordedApi());

  RatesBloc build() =>
      RatesBloc(repository: RatesRepositoryImpl(api.frankfurter()));

  blocTest<RatesBloc, RatesState>(
    'loads rates for the requested base',
    build: build,
    act: (bloc) => bloc.add(const RatesRequested(base: 'EUR', quotes: quotes)),
    verify: (bloc) {
      expect(bloc.state.status, RatesStatus.success);
      expect(bloc.state.latest!.rates, hasLength(5));
      expect(bloc.state.base, 'EUR');
    },
  );

  blocTest<RatesBloc, RatesState>(
    'shows a failure with a message when nothing loaded yet',
    setUp: () => api.offline = true,
    build: build,
    act: (bloc) => bloc.add(const RatesRequested(base: 'EUR', quotes: quotes)),
    verify: (bloc) {
      expect(bloc.state.status, RatesStatus.failure);
      expect(bloc.state.errorMessage, contains('Check your connection'));
    },
  );

  blocTest<RatesBloc, RatesState>(
    'loads again after a failure',
    setUp: () => api.offline = true,
    build: build,
    act: (bloc) async {
      bloc.add(const RatesRequested(base: 'EUR', quotes: quotes));
      await Future<void>.delayed(Duration.zero);
      api.offline = false;
      bloc.add(const RatesReloaded());
    },
    verify: (bloc) {
      expect(bloc.state.status, RatesStatus.success);
      expect(api.requests, hasLength(2));
    },
  );

  blocTest<RatesBloc, RatesState>(
    'keeps the rates on screen when a pull to refresh fails',
    build: build,
    act: (bloc) async {
      bloc.add(const RatesRequested(base: 'EUR', quotes: quotes));
      await Future<void>.delayed(Duration.zero);
      api.failWith = 503;
      bloc.add(const RatesReloaded());
    },
    verify: (bloc) {
      expect(bloc.state.status, RatesStatus.success);
      expect(bloc.state.latest, isNotNull);
      expect(bloc.state.refreshFailed, isTrue);
    },
  );

  blocTest<RatesBloc, RatesState>(
    'drops old rates when the base changes',
    build: build,
    act: (bloc) async {
      bloc.add(const RatesRequested(base: 'EUR', quotes: quotes));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const RatesRequested(base: 'USD', quotes: quotes));
    },
    verify: (bloc) {
      expect(bloc.state.latest!.base, 'USD');
    },
  );

  blocTest<RatesBloc, RatesState>(
    'reads the converter amount in the base currency',
    build: build,
    act: (bloc) => bloc.add(const ConverterAmountChanged('250,50')),
    verify: (bloc) => expect(bloc.state.amount, const Money(25050, 'EUR')),
  );

  blocTest<RatesBloc, RatesState>(
    'has no converter amount for text that is not a number',
    build: build,
    act: (bloc) => bloc.add(const ConverterAmountChanged('abc')),
    verify: (bloc) => expect(bloc.state.amount, isNull),
  );
}
