import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'features/rates/presentation/bloc/rates_bloc.dart';
import 'features/rates/presentation/pages/rates_page.dart';
import 'features/settings/domain/app_settings.dart';
import 'features/settings/presentation/cubit/settings_cubit.dart';
import 'features/settings/presentation/pages/settings_page.dart';
import 'features/trips/presentation/pages/trips_page.dart';

/// The three top level tabs: Trips, Rates and Settings.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _ratesTab = 1;

  int _index = 0;

  /// Tabs are built on their first visit and kept alive after that.
  final Set<int> _visited = {0};

  void _select(int index) {
    setState(() {
      _index = index;
      _visited.add(index);
    });
    if (index == _ratesTab) {
      final rates = context.read<RatesBloc>();
      if (rates.state.status == RatesStatus.initial) {
        _requestRates(context.read<SettingsCubit>().state);
      }
    }
  }

  void _requestRates(AppSettings settings) {
    context.read<RatesBloc>().add(
      RatesRequested(base: settings.homeCurrency, quotes: settings.watchlist),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SettingsCubit, AppSettings>(
      listenWhen: (previous, current) =>
          previous.homeCurrency != current.homeCurrency ||
          previous.watchlist != current.watchlist,
      listener: (context, settings) {
        if (context.read<RatesBloc>().state.status != RatesStatus.initial) {
          _requestRates(settings);
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            for (final (i, page) in const [
              TripsPage(),
              RatesPage(),
              SettingsPage(),
            ].indexed)
              _visited.contains(i) ? page : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.luggage_outlined),
              selectedIcon: Icon(Icons.luggage),
              label: 'Trips',
            ),
            NavigationDestination(
              icon: Icon(Icons.currency_exchange_outlined),
              selectedIcon: Icon(Icons.currency_exchange),
              label: 'Rates',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
