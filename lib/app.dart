import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/network/frankfurter_client.dart';
import 'core/storage/key_value_store.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/clock.dart';
import 'core/utils/id_generator.dart';
import 'features/currencies/data/currencies_repository_impl.dart';
import 'features/currencies/domain/currencies_repository.dart';
import 'features/currencies/presentation/cubit/currencies_cubit.dart';
import 'features/expenses/data/expenses_repository_impl.dart';
import 'features/expenses/domain/expenses_repository.dart';
import 'features/rates/data/historical_rates_repository_impl.dart';
import 'features/rates/data/rates_repository_impl.dart';
import 'features/rates/domain/historical_rates_repository.dart';
import 'features/rates/domain/rates_repository.dart';
import 'features/rates/presentation/bloc/rates_bloc.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/settings/domain/app_settings.dart';
import 'features/settings/presentation/cubit/settings_cubit.dart';
import 'features/trips/data/sample_data.dart';
import 'features/trips/data/trips_repository_impl.dart';
import 'features/trips/domain/trips_repository.dart';
import 'features/trips/presentation/bloc/trips_bloc.dart';
import 'home_shell.dart';

/// Everything the widget tree needs from outside, built once in `main`.
class AppDependencies {
  AppDependencies({
    required this.config,
    required this.store,
    required this.client,
    required this.sampleData,
    this.clock = const Clock(),
    IdGenerator? ids,
  }) : ids = ids ?? IdGenerator();

  final AppConfig config;
  final KeyValueStore store;
  final FrankfurterClient client;
  final SampleData sampleData;
  final Clock clock;
  final IdGenerator ids;
}

class TripWalletApp extends StatelessWidget {
  const TripWalletApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final deps = dependencies;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: deps.config),
        RepositoryProvider.value(value: deps.clock),
        RepositoryProvider.value(value: deps.ids),
        RepositoryProvider.value(value: deps.sampleData),
        RepositoryProvider<TripsRepository>(
          create: (_) => TripsRepositoryImpl(deps.store),
        ),
        RepositoryProvider<ExpensesRepository>(
          create: (_) => ExpensesRepositoryImpl(deps.store),
        ),
        RepositoryProvider<RatesRepository>(
          create: (_) => RatesRepositoryImpl(deps.client),
        ),
        RepositoryProvider<HistoricalRatesRepository>(
          create: (_) => HistoricalRatesRepositoryImpl(deps.client),
        ),
        RepositoryProvider<CurrenciesRepository>(
          create: (_) =>
              CurrenciesRepositoryImpl(client: deps.client, store: deps.store),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => SettingsCubit(SettingsRepository(deps.store)),
          ),
          BlocProvider(
            create: (context) =>
                TripsBloc(repository: context.read<TripsRepository>())
                  ..add(const TripsLoadRequested()),
          ),
          BlocProvider(
            create: (context) =>
                CurrenciesCubit(context.read<CurrenciesRepository>())
                  ..refresh(),
          ),
          BlocProvider(
            create: (context) =>
                RatesBloc(repository: context.read<RatesRepository>()),
          ),
        ],
        child: BlocSelector<SettingsCubit, AppSettings, ThemeMode>(
          selector: (settings) => settings.themeMode,
          builder: (context, themeMode) => MaterialApp(
            title: 'Trip Wallet',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            home: const HomeShell(),
          ),
        ),
      ),
    );
  }
}
