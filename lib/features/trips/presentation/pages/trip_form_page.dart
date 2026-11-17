import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../core/widgets/date_field.dart';
import '../../../currencies/presentation/widgets/currency_field.dart';
import '../../domain/trip.dart';

/// Creates or edits a trip. Pops with the saved [Trip], or null.
class TripFormPage extends StatefulWidget {
  const TripFormPage({super.key, this.trip, required this.defaultHomeCurrency});

  final Trip? trip;
  final String defaultHomeCurrency;

  static Future<Trip?> open(
    BuildContext context, {
    Trip? trip,
    required String defaultHomeCurrency,
  }) {
    return Navigator.of(context).push<Trip>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            TripFormPage(trip: trip, defaultHomeCurrency: defaultHomeCurrency),
      ),
    );
  }

  @override
  State<TripFormPage> createState() => _TripFormPageState();
}

class _TripFormPageState extends State<TripFormPage> {
  static final _firstDate = DateTime(2000);
  static final _lastDate = DateTime(2100, 12, 31);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _destination;
  late DateTime _start;
  late DateTime _end;
  late String _homeCurrency;
  String? _dateError;

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    final today = Dates.dateOnly(context.read<Clock>().now());
    _name = TextEditingController(text: trip?.name ?? '');
    _destination = TextEditingController(text: trip?.destination ?? '');
    _start = trip?.startDate ?? today;
    _end = trip?.endDate ?? today.add(const Duration(days: 6));
    _homeCurrency = trip?.homeCurrency ?? widget.defaultHomeCurrency;
  }

  @override
  void dispose() {
    _name.dispose();
    _destination.dispose();
    super.dispose();
  }

  void _save() {
    final datesValid = !_end.isBefore(_start);
    setState(() {
      _dateError = datesValid ? null : 'The trip cannot end before it starts';
    });
    final fieldsValid = _formKey.currentState!.validate();
    if (!fieldsValid || !datesValid) return;

    final existing = widget.trip;
    final trip = existing == null
        ? Trip(
            id: context.read<IdGenerator>().next(),
            name: _name.text.trim(),
            destination: _destination.text.trim(),
            startDate: _start,
            endDate: _end,
            homeCurrency: _homeCurrency,
          )
        : existing.copyWith(
            name: _name.text.trim(),
            destination: _destination.text.trim(),
            startDate: _start,
            endDate: _end,
            homeCurrency: _homeCurrency,
          );
    Navigator.of(context).pop(trip);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.trip == null ? 'New trip' : 'Edit trip'),
        actions: [
          TextButton(
            key: const Key('trip-save'),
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
              key: const Key('trip-name'),
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Trip name'),
              maxLength: 40,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Give the trip a name'
                  : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('trip-destination'),
              controller: _destination,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Destination (optional)',
              ),
              maxLength: 40,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DateField(
                    key: const Key('trip-start'),
                    label: 'First day',
                    value: _start,
                    firstDate: _firstDate,
                    lastDate: _lastDate,
                    onChanged: (date) => setState(() => _start = date),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DateField(
                    key: const Key('trip-end'),
                    label: 'Last day',
                    value: _end,
                    firstDate: _firstDate,
                    lastDate: _lastDate,
                    errorText: _dateError,
                    onChanged: (date) => setState(() => _end = date),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CurrencyField(
              key: const Key('trip-home-currency'),
              label: 'Home currency',
              value: _homeCurrency,
              onChanged: (code) => setState(() => _homeCurrency = code),
            ),
            const SizedBox(height: 8),
            Text(
              'The currency you think in at home.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
