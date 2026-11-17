import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/currencies_repository.dart';
import '../../domain/currency.dart';

class CurrenciesState extends Equatable {
  const CurrenciesState({required this.currencies, this.refreshing = false});

  final List<Currency> currencies;
  final bool refreshing;

  Currency? byCode(String code) {
    for (final currency in currencies) {
      if (currency.code == code) return currency;
    }
    return null;
  }

  CurrenciesState copyWith({List<Currency>? currencies, bool? refreshing}) {
    return CurrenciesState(
      currencies: currencies ?? this.currencies,
      refreshing: refreshing ?? this.refreshing,
    );
  }

  @override
  List<Object?> get props => [currencies, refreshing];
}

/// Serves the currency list from the device at once and refreshes it from
/// the API in the background. A failed refresh keeps the list it had.
class CurrenciesCubit extends Cubit<CurrenciesState> {
  CurrenciesCubit(this._repository)
    : super(CurrenciesState(currencies: _repository.current()));

  final CurrenciesRepository _repository;

  Future<void> refresh() async {
    if (state.refreshing) return;
    emit(state.copyWith(refreshing: true));
    try {
      final currencies = await _repository.refresh();
      emit(CurrenciesState(currencies: currencies));
    } on Object {
      emit(state.copyWith(refreshing: false));
    }
  }
}
