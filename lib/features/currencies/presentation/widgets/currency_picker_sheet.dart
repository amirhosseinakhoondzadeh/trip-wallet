import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
import '../cubit/currencies_cubit.dart';

/// Opens a searchable list of currencies. Resolves to the chosen code, or
/// null when dismissed.
Future<String?> showCurrencyPicker(
  BuildContext context, {
  String? selected,
  Set<String> exclude = const {},
}) {
  final cubit = context.read<CurrenciesCubit>();
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: CurrencyPickerSheet(selected: selected, exclude: exclude),
    ),
  );
}

class CurrencyPickerSheet extends StatefulWidget {
  const CurrencyPickerSheet({
    super.key,
    this.selected,
    this.exclude = const {},
  });

  final String? selected;
  final Set<String> exclude;

  @override
  State<CurrencyPickerSheet> createState() => _CurrencyPickerSheetState();
}

class _CurrencyPickerSheetState extends State<CurrencyPickerSheet> {
  String _query = '';

  List<Currency> _filter(List<Currency> all) {
    final query = _query.trim().toLowerCase();
    return all.where((currency) {
      if (widget.exclude.contains(currency.code)) return false;
      if (query.isEmpty) return true;
      return currency.code.toLowerCase().contains(query) ||
          currency.name.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, controller) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: false,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search by code or name',
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: BlocBuilder<CurrenciesCubit, CurrenciesState>(
                builder: (context, state) {
                  final currencies = _filter(state.currencies);
                  if (currencies.isEmpty) {
                    return const Center(child: Text('No currency matches'));
                  }
                  return ListView.builder(
                    controller: controller,
                    itemCount: currencies.length,
                    itemBuilder: (context, index) {
                      final currency = currencies[index];
                      final isSelected = currency.code == widget.selected;
                      return ListTile(
                        key: ValueKey('currency-${currency.code}'),
                        leading: CircleAvatar(
                          child: Text(
                            currency.symbol.length > 3
                                ? currency.code.substring(0, 1)
                                : currency.symbol,
                          ),
                        ),
                        title: Text(currency.code),
                        subtitle: Text(currency.name),
                        trailing: isSelected ? const Icon(Icons.check) : null,
                        selected: isSelected,
                        onTap: () => Navigator.of(context).pop(currency.code),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
