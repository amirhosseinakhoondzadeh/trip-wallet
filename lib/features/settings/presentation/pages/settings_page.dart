import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../currencies/presentation/cubit/currencies_cubit.dart';
import '../../../currencies/presentation/widgets/currency_picker_sheet.dart';
import '../../../trips/data/sample_data.dart';
import '../../../trips/presentation/bloc/trips_bloc.dart';
import '../cubit/settings_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _restoreSamples(BuildContext context) async {
    final sampleData = context.read<SampleData>();
    final trips = context.read<TripsBloc>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Restore example trips?',
      message:
          'Your trips and expenses on this device are replaced by the '
          'example trips.',
      confirmLabel: 'Restore',
      destructive: true,
    );
    if (!confirmed) return;
    await sampleData.restore();
    trips.add(const TripsLoadRequested());
    messenger.showSnackBar(
      const SnackBar(content: Text('Example trips restored')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final cubit = context.read<SettingsCubit>();
    final theme = Theme.of(context);
    final source = Uri.parse(context.read<AppConfig>().ratesApiUrl).authority;
    final homeName = context.select<CurrenciesCubit, String?>(
      (c) => c.state.byCode(settings.homeCurrency)?.name,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionTitle('Currencies'),
          ListTile(
            key: const Key('settings-home-currency'),
            leading: const Icon(Icons.home_outlined),
            title: const Text('Home currency'),
            subtitle: Text(
              homeName == null
                  ? settings.homeCurrency
                  : '${settings.homeCurrency}, $homeName',
            ),
            onTap: () async {
              final code = await showCurrencyPicker(
                context,
                selected: settings.homeCurrency,
              );
              if (code != null) await cubit.setHomeCurrency(code);
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text('On the Rates tab', style: theme.textTheme.bodyMedium),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final code in settings.watchlist)
                  InputChip(
                    key: ValueKey('watch-$code'),
                    label: Text(code),
                    onDeleted: settings.watchlist.length > 1
                        ? () => cubit.removeFromWatchlist(code)
                        : null,
                  ),
                ActionChip(
                  key: const Key('watch-add'),
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                  onPressed: () async {
                    final code = await showCurrencyPicker(
                      context,
                      exclude: settings.watchlist.toSet(),
                    );
                    if (code != null) await cubit.addToWatchlist(code);
                  },
                ),
              ],
            ),
          ),
          const _SectionTitle('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (modes) => cubit.setThemeMode(modes.first),
            ),
          ),
          const _SectionTitle('Data'),
          ListTile(
            key: const Key('settings-restore'),
            leading: const Icon(Icons.restore_outlined),
            title: const Text('Restore example trips'),
            subtitle: const Text('Replaces the trips on this device'),
            onTap: () => _restoreSamples(context),
          ),
          const _SectionTitle('About'),
          ListTile(
            leading: const Icon(Icons.currency_exchange),
            title: const Text('Exchange rates by Frankfurter'),
            subtitle: Text('Source: $source'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
