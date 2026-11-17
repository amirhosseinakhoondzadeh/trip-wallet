import '../../../core/date/dates.dart';
import '../domain/trip.dart';

abstract final class TripJson {
  static Map<String, dynamic> toJson(Trip trip) => {
    'id': trip.id,
    'name': trip.name,
    'destination': trip.destination,
    'start_date': Dates.toIso(trip.startDate),
    'end_date': Dates.toIso(trip.endDate),
    'home_currency': trip.homeCurrency,
  };

  static Trip fromJson(Map<String, dynamic> json) => Trip(
    id: json['id'] as String,
    name: json['name'] as String,
    destination: (json['destination'] as String?) ?? '',
    startDate: Dates.parseIso(json['start_date'] as String),
    endDate: Dates.parseIso(json['end_date'] as String),
    homeCurrency: json['home_currency'] as String,
  );
}
