import 'package:equatable/equatable.dart';

class ExchangeRate extends Equatable {
  const ExchangeRate({required this.quote, required this.rate});

  /// The currency one unit of the base buys.
  final String quote;

  /// Units of [quote] per one unit of the base currency.
  final double rate;

  @override
  List<Object?> get props => [quote, rate];
}

/// One rate and the day it was published, which can be earlier than the day
/// that was asked for.
class DatedRate extends Equatable {
  const DatedRate({required this.date, required this.rate});

  /// The publication date the API reports.
  final DateTime date;

  /// Units of the quote currency per one unit of the base currency.
  final double rate;

  @override
  List<Object?> get props => [date, rate];
}

/// The newest published reference rates for one base currency.
class LatestRates extends Equatable {
  const LatestRates({
    required this.base,
    required this.date,
    required this.rates,
  });

  final String base;

  /// The publication date the API reports for these rates.
  final DateTime date;

  /// Sorted by quote currency code.
  final List<ExchangeRate> rates;

  @override
  List<Object?> get props => [base, date, rates];
}
