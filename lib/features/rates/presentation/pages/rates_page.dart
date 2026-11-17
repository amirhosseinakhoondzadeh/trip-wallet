import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../../../core/money/money_format.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../currencies/presentation/cubit/currencies_cubit.dart';
import '../bloc/rates_bloc.dart';
import '../widgets/rate_tile.dart';

class RatesPage extends StatelessWidget {
  const RatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rates')),
      body: BlocConsumer<RatesBloc, RatesState>(
        listenWhen: (previous, current) =>
            current.refreshFailed && !previous.refreshFailed,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage ?? 'Could not refresh rates.'),
            ),
          );
        },
        builder: (context, state) {
          switch (state.status) {
            case RatesStatus.initial:
            case RatesStatus.loading:
              return const LoadingView();
            case RatesStatus.failure:
              return ErrorView(
                message: state.errorMessage ?? 'Could not load rates.',
                onRetry: () =>
                    context.read<RatesBloc>().add(const RatesReloaded()),
              );
            case RatesStatus.success:
              return _RatesList(state: state);
          }
        },
      ),
    );
  }
}

class _RatesList extends StatelessWidget {
  const _RatesList({required this.state});

  final RatesState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final latest = state.latest!;
    final currencies = context.watch<CurrenciesCubit>().state;
    final amount = state.amount;

    return RefreshIndicator(
      onRefresh: () async {
        final bloc = context.read<RatesBloc>()..add(const RatesReloaded());
        await bloc.stream.firstWhere((s) => s.status != RatesStatus.loading);
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: _ConverterCard(state: state),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Reference rates of ${Dates.full(latest.date)}',
              key: const Key('rates-date'),
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          for (final rate in latest.rates)
            RateTile(
              key: ValueKey('rate-${rate.quote}'),
              base: latest.base,
              rate: rate,
              name: currencies.byCode(rate.quote)?.name,
              amount: amount,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              'Rates by Frankfurter (frankfurter.dev). Reference rates, '
              'not live market quotes. Pull down to refresh.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConverterCard extends StatefulWidget {
  const _ConverterCard({required this.state});

  final RatesState state;

  @override
  State<_ConverterCard> createState() => _ConverterCardState();
}

class _ConverterCardState extends State<_ConverterCard> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.state.amountText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.state.base;
    final invalid =
        _controller.text.trim().isNotEmpty && widget.state.amount == null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          key: const Key('converter-amount'),
          controller: _controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Convert from $base',
            prefixText: '${MoneyFormat.symbolFor(base)} ',
            errorText: invalid ? 'Enter an amount, for example 100' : null,
          ),
          onChanged: (text) =>
              context.read<RatesBloc>().add(ConverterAmountChanged(text)),
        ),
      ),
    );
  }
}
