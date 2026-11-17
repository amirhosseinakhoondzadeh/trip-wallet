import 'package:equatable/equatable.dart';

import '../../../core/date/dates.dart';

class Trip extends Equatable {
  const Trip({
    required this.id,
    required this.name,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.homeCurrency,
  });

  final String id;
  final String name;
  final String destination;

  /// First and last calendar day of the trip, both included.
  final DateTime startDate;
  final DateTime endDate;

  /// The currency the traveller thinks in, for example EUR for someone who
  /// lives in Berlin.
  final String homeCurrency;

  int get lengthInDays => Dates.daysInclusive(startDate, endDate);

  bool includes(DateTime day) {
    final date = Dates.dateOnly(day);
    return !date.isBefore(Dates.dateOnly(startDate)) &&
        !date.isAfter(Dates.dateOnly(endDate));
  }

  TripPhase phaseOn(DateTime today) {
    final date = Dates.dateOnly(today);
    if (date.isBefore(Dates.dateOnly(startDate))) return TripPhase.upcoming;
    if (date.isAfter(Dates.dateOnly(endDate))) return TripPhase.past;
    return TripPhase.ongoing;
  }

  Trip copyWith({
    String? name,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    String? homeCurrency,
  }) {
    return Trip(
      id: id,
      name: name ?? this.name,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      homeCurrency: homeCurrency ?? this.homeCurrency,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    destination,
    startDate,
    endDate,
    homeCurrency,
  ];
}

enum TripPhase { upcoming, ongoing, past }
