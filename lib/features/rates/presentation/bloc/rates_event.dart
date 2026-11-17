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
  const RatesReloaded({this.done});

  /// Completed when the reload has finished, whether it worked or not.
  /// Pull to refresh waits on it: a reload that brings the same rates
  /// emits no new state, so waiting on the state stream never ends.
  final Completer<void>? done;
}

/// The converter amount field changed.
final class ConverterAmountChanged extends RatesEvent {
  const ConverterAmountChanged(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}
