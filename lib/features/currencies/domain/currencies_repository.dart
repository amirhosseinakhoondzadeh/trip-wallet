import 'currency.dart';

abstract interface class CurrenciesRepository {
  /// The list kept on the device: the last list fetched, or the built-in
  /// list when nothing was fetched yet. Never empty.
  List<Currency> current();

  /// Fetches the list from the API, stores it and returns it.
  Future<List<Currency>> refresh();
}
