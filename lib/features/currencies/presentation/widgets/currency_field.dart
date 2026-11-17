import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/currencies_cubit.dart';
import 'currency_picker_sheet.dart';

/// A form field that shows a currency code and opens the picker on tap.
class CurrencyField extends StatelessWidget {
  const CurrencyField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final name = context.select<CurrenciesCubit, String?>(
      (cubit) => cubit.state.byCode(value)?.name,
    );
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () async {
        final picked = await showCurrencyPicker(context, selected: value);
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.expand_more),
        ),
        child: Text(name == null ? value : '$value, $name'),
      ),
    );
  }
}
