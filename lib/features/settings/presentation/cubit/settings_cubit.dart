import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../../data/settings_repository.dart';
import '../../domain/app_settings.dart';

class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._repository) : super(_repository.load());

  final SettingsRepository _repository;

  Future<void> setHomeCurrency(String code) =>
      _update(state.copyWith(homeCurrency: code));

  Future<void> addToWatchlist(String code) async {
    if (state.watchlist.contains(code)) return;
    final list = [...state.watchlist, code]..sort();
    await _update(state.copyWith(watchlist: list));
  }

  Future<void> removeFromWatchlist(String code) async {
    if (state.watchlist.length <= 1) return;
    final list = state.watchlist.where((c) => c != code).toList();
    await _update(state.copyWith(watchlist: list));
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _update(state.copyWith(themeMode: mode));

  Future<void> _update(AppSettings settings) async {
    if (settings == state) return;
    emit(settings);
    await _repository.save(settings);
  }
}
