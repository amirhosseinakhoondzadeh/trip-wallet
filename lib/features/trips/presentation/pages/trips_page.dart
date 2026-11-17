import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/clock.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../bloc/trips_bloc.dart';
import '../widgets/trip_card.dart';
import 'trip_detail_page.dart';
import 'trip_form_page.dart';

class TripsPage extends StatelessWidget {
  const TripsPage({super.key});

  Future<void> _addTrip(BuildContext context) async {
    final bloc = context.read<TripsBloc>();
    final trip = await TripFormPage.open(
      context,
      defaultHomeCurrency: context.read<SettingsCubit>().state.homeCurrency,
    );
    if (trip != null) bloc.add(TripSaved(trip));
  }

  @override
  Widget build(BuildContext context) {
    final today = context.read<Clock>().now();
    return Scaffold(
      appBar: AppBar(title: const Text('Trips')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-trip'),
        onPressed: () => _addTrip(context),
        icon: const Icon(Icons.add),
        label: const Text('New trip'),
      ),
      body: BlocBuilder<TripsBloc, TripsState>(
        builder: (context, state) {
          switch (state.status) {
            case TripsStatus.initial:
            case TripsStatus.loading:
              return const LoadingView();
            case TripsStatus.failure when state.summaries.isEmpty:
              return ErrorView(
                message: state.errorMessage ?? 'Something went wrong.',
                onRetry: () =>
                    context.read<TripsBloc>().add(const TripsLoadRequested()),
              );
            case TripsStatus.failure:
            case TripsStatus.success:
              if (state.summaries.isEmpty) {
                return EmptyView(
                  icon: Icons.luggage_outlined,
                  title: 'No trips yet',
                  message: 'Add a trip, then log what you spend on it.',
                  actionLabel: 'Add a trip',
                  onAction: () => _addTrip(context),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: state.summaries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final summary = state.summaries[index];
                  return TripCard(
                    key: ValueKey('trip-${summary.trip.id}'),
                    summary: summary,
                    today: today,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TripDetailPage(tripId: summary.trip.id),
                      ),
                    ),
                  );
                },
              );
          }
        },
      ),
    );
  }
}
