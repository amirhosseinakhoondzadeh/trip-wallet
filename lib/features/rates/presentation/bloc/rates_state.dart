part of 'rates_bloc.dart';

enum RatesStatus { initial, loading, success, failure }

final class RatesState extends Equatable {
  const RatesState({
    this.status = RatesStatus.initial,
    this.base = 'EUR',
    this.quotes = const [],
    this.latest,
    this.amountText = '100',
    this.isSaved = false,
    this.refreshFailed = false,
    this.errorMessage,
  });

  final RatesStatus status;
  final String base;
  final List<String> quotes;
  final LatestRates? latest;

  /// [latest] was read from the device, not fetched since the app started:
  /// the rates service has not answered yet or could not be reached.
  final bool isSaved;

  /// What the user typed into the converter, in the base currency.
  final String amountText;

  /// A reload failed while older rates were on screen; they stay shown.
  final bool refreshFailed;
  final String? errorMessage;

  /// The converter amount, or null when the field does not hold a valid
  /// amount.
  Money? get amount {
    final result = AmountParser.parse(amountText, base);
    return result.money;
  }

  RatesState copyWith({
    RatesStatus? status,
    String? base,
    List<String>? quotes,
    LatestRates? latest,
    bool clearLatest = false,
    String? amountText,
    bool? isSaved,
    bool? refreshFailed,
    String? errorMessage,
  }) {
    return RatesState(
      status: status ?? this.status,
      base: base ?? this.base,
      quotes: quotes ?? this.quotes,
      latest: clearLatest ? null : (latest ?? this.latest),
      amountText: amountText ?? this.amountText,
      isSaved: isSaved ?? (!clearLatest && this.isSaved),
      refreshFailed: refreshFailed ?? false,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    base,
    quotes,
    latest,
    amountText,
    isSaved,
    refreshFailed,
    errorMessage,
  ];
}
