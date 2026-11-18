import 'package:equatable/equatable.dart';

/// An exchange rate together with the day it was published for.
class DatedRate extends Equatable {
  const DatedRate({required this.rate, required this.date});

  /// Units of the quote currency per one unit of the base currency.
  final double rate;

  /// The date the API reports for [rate]. Can be earlier than the date that
  /// was asked for, for example when that day was a weekend.
  final DateTime date;

  @override
  List<Object?> get props => [rate, date];
}
