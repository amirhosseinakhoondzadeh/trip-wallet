/// Build-time configuration.
///
/// The rates API base URL can be changed at build time, for example to point
/// the app at the local replay server in `tool/`:
///
/// ```sh
/// flutter run --dart-define=RATES_API_URL=http://127.0.0.1:8787
/// ```
class AppConfig {
  const AppConfig({required this.ratesApiUrl});

  factory AppConfig.fromEnvironment() {
    const url = String.fromEnvironment(
      'RATES_API_URL',
      defaultValue: defaultRatesApiUrl,
    );
    return AppConfig(ratesApiUrl: url);
  }

  static const defaultRatesApiUrl = 'https://api.frankfurter.dev';

  /// Scheme and host of the Frankfurter API, without a trailing slash.
  final String ratesApiUrl;
}
