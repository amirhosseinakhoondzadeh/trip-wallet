part of 'rates_bloc.dart';

sealed class RatesEvent extends Equatable {
  const RatesEvent();

  @override
  List<Object?> get props => [];
}

/// Load rates for a base currency and a list of quote currencies.
final class RatesRequested extends RatesEvent {
  const RatesRequested({required this.base, required this.quotes});

  final String base;
  final List<String> quotes;

  @override
  List<Object?> get props => [base, quotes];
}

/// Load the same rates again: the "Try again" button and pull to refresh.
final class RatesReloaded extends RatesEvent {
  const RatesReloaded();
}

/// The converter amount field changed.
final class ConverterAmountChanged extends RatesEvent {
  const ConverterAmountChanged(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}
