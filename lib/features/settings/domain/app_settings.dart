import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

class AppSettings extends Equatable {
  const AppSettings({
    this.homeCurrency = 'EUR',
    this.watchlist = defaultWatchlist,
    this.themeMode = ThemeMode.system,
  });

  static const defaultWatchlist = ['CHF', 'EUR', 'GBP', 'JPY', 'THB', 'USD'];

  /// Base currency of the Rates tab and the default for new trips.
  final String homeCurrency;

  /// Currencies shown on the Rates tab.
  final List<String> watchlist;
  final ThemeMode themeMode;

  AppSettings copyWith({
    String? homeCurrency,
    List<String>? watchlist,
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      homeCurrency: homeCurrency ?? this.homeCurrency,
      watchlist: watchlist ?? this.watchlist,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => {
    'home_currency': homeCurrency,
    'watchlist': watchlist,
    'theme_mode': themeMode.name,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      homeCurrency: (json['home_currency'] as String?) ?? 'EUR',
      watchlist:
          (json['watchlist'] as List?)?.cast<String>() ?? defaultWatchlist,
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == json['theme_mode'],
        orElse: () => ThemeMode.system,
      ),
    );
  }

  @override
  List<Object?> get props => [homeCurrency, watchlist, themeMode];
}
