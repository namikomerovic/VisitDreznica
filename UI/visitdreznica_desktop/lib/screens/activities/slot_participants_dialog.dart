import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:visitdreznica_core/visitdreznica_core.dart';

import '../../widgets/reservation_status_chip.dart';

/// Lista gostiju prijavljenih na jedan termin aktivnosti.
Future<void> showSlotParticipants(BuildContext context, {required Activity activity, required ActivitySlot slot}) =>
    showDialog<void>(
      context: context,
      builder: (_) => _SlotParticipantsDialog(activity: activity, slot: slot),
    );

class _SlotParticipantsDialog extends StatefulWidget {
  const _SlotParticipantsDialog({required this.activity, required this.slot});

  final Activity activity;
  final ActivitySlot slot;

  @override
  State<_SlotParticipantsDialog> createState() => _SlotParticipantsDialogState();
}

class _SlotParticipantsDialogState extends State<_SlotParticipantsDialog> {
  late final Future<PageResult<Reservation>> _future;

  @override
  void initState() {
    super.initState();
    _future = ReservationService(context.read<ApiClient>()).getPage(
      ReservationSearch(activitySlotId: widget.slot.id),
      pageSize: 100,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr.registeredGuests),
                Text(
                  '${widget.activity.name} · ${Formatters.dateTime(widget.slot.startTime)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(tooltip: tr.close, onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
        ],
      ),
      content: SizedBox(
        width: 560,
        height: 380,
        child: FutureBuilder<PageResult<Reservation>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              final error = snapshot.error;
              return Center(child: Text(error is ApiException ? error.message : tr.loadError));
            }

            final reservations = snapshot.data!.items;

            if (reservations.isEmpty) {
              return Center(child: Text(tr.noRegisteredGuests));
            }

            return ListView.separated(
              itemCount: reservations.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final reservation = reservations[index];

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: Text(reservation.userFullName),
                  subtitle: Text(reservation.quantityLabel, style: theme.textTheme.bodySmall),
                  trailing: ReservationStatusChip(status: reservation.status),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
