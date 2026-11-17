import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/features/settings/data/settings_repository.dart';
import 'package:trip_wallet/features/settings/domain/app_settings.dart';
import 'package:trip_wallet/features/settings/presentation/cubit/settings_cubit.dart';

void main() {
  late InMemoryKeyValueStore store;

  setUp(() => store = InMemoryKeyValueStore());

  SettingsCubit build() => SettingsCubit(SettingsRepository(store));

  test('starts with the defaults', () {
    expect(build().state, const AppSettings());
    expect(build().state.homeCurrency, 'EUR');
  });

  test('remembers changes across launches', () async {
    final cubit = build();
    await cubit.setHomeCurrency('GBP');
    await cubit.setThemeMode(ThemeMode.dark);
    await cubit.addToWatchlist('SEK');

    final next = build().state;
    expect(next.homeCurrency, 'GBP');
    expect(next.themeMode, ThemeMode.dark);
    expect(next.watchlist, contains('SEK'));
  });

  test('keeps the watchlist sorted and without duplicates', () async {
    final cubit = build();
    await cubit.addToWatchlist('AUD');
    await cubit.addToWatchlist('AUD');
    expect(cubit.state.watchlist.first, 'AUD');
    expect(cubit.state.watchlist.where((c) => c == 'AUD'), hasLength(1));
  });

  test('never empties the watchlist', () async {
    final cubit = build();
    for (final code in [...cubit.state.watchlist]) {
      await cubit.removeFromWatchlist(code);
    }
    expect(cubit.state.watchlist, hasLength(1));
  });

  test('falls back to defaults when stored settings are unreadable', () {
    store = InMemoryKeyValueStore({'settings.v1': 'not json'});
    expect(build().state, const AppSettings());
  });
}
