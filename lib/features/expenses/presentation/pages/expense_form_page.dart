import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../../../core/money/amount_parser.dart';
import '../../../../core/money/money_format.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../core/widgets/date_field.dart';
import '../../../currencies/presentation/widgets/currency_field.dart';
import '../../../trips/domain/trip.dart';
import '../../domain/expense.dart';
import '../../domain/expense_category.dart';
import '../widgets/category_icon.dart';

/// Creates or edits an expense. Pops with the saved [Expense], or with null
/// when the user leaves without saving.
class ExpenseFormPage extends StatefulWidget {
  const ExpenseFormPage({
    super.key,
    required this.trip,
    this.expense,
    this.defaultCurrency,
  });

  final Trip trip;
  final Expense? expense;
  final String? defaultCurrency;

  static Future<Expense?> open(
    BuildContext context, {
    required Trip trip,
    Expense? expense,
    String? defaultCurrency,
  }) {
    return Navigator.of(context).push<Expense>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ExpenseFormPage(
          trip: trip,
          expense: expense,
          defaultCurrency: defaultCurrency,
        ),
      ),
    );
  }

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _currency;
  late DateTime _date;
  late ExpenseCategory _category;

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    _title = TextEditingController(text: expense?.title ?? '');
    _amount = TextEditingController(
      text: expense == null ? '' : MoneyFormat.plain(expense.amount),
    );
    _note = TextEditingController(text: expense?.note ?? '');
    _currency =
        expense?.currencyCode ??
        widget.defaultCurrency ??
        widget.trip.homeCurrency;
    _category = expense?.category ?? ExpenseCategory.food;
    _date = expense?.date ?? _defaultDate();
  }

  DateTime _defaultDate() {
    final today = Dates.dateOnly(context.read<Clock>().now());
    if (widget.trip.includes(today)) return today;
    if (today.isBefore(widget.trip.startDate)) return widget.trip.startDate;
    return widget.trip.endDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amount = AmountParser.parse(_amount.text, _currency).money!;
    final existing = widget.expense;
    final expense = existing == null
        ? Expense(
            id: context.read<IdGenerator>().next(),
            tripId: widget.trip.id,
            title: _title.text.trim(),
            amount: amount,
            date: _date,
            category: _category,
            note: _note.text.trim(),
          )
        : existing.copyWith(
            title: _title.text.trim(),
            amount: amount,
            date: _date,
            category: _category,
            note: _note.text.trim(),
          );
    Navigator.of(context).pop(expense);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit expense' : 'New expense'),
        actions: [
          TextButton(
            key: const Key('expense-save'),
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('expense-title'),
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'What was it for'),
              maxLength: 60,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Give the expense a name'
                  : null,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    key: const Key('expense-amount'),
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Amount',
                      prefixText: '${MoneyFormat.symbolFor(_currency)} ',
                    ),
                    validator: (value) {
                      final result = AmountParser.parse(value ?? '', _currency);
                      return result.isValid
                          ? null
                          : AmountParser.messageFor(result.error!, _currency);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: CurrencyField(
                    key: const Key('expense-currency'),
                    label: 'Currency',
                    value: _currency,
                    onChanged: (code) => setState(() => _currency = code),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DateField(
              key: const Key('expense-date'),
              label: 'Date',
              value: _date,
              firstDate: widget.trip.startDate,
              lastDate: widget.trip.endDate,
              onChanged: (date) => setState(() => _date = date),
            ),
            const SizedBox(height: 16),
            Text('Category', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in ExpenseCategory.values)
                  ChoiceChip(
                    key: ValueKey('category-${category.name}'),
                    avatar: Icon(category.icon, size: 18),
                    label: Text(category.label),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('expense-note'),
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
              maxLines: 2,
              maxLength: 120,
            ),
          ],
        ),
      ),
    );
  }
}
