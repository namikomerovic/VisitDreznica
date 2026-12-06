import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:visitdreznica_core/visitdreznica_core.dart';

import '../../widgets/reservation_status_chip.dart';

/// Statusi rezervacija koje zauzimaju opremu (i završeni najmovi, radi pregleda dana).
const occupyingStatuses = {
  ReservationStatus.pending,
  ReservationStatus.confirmed,
  ReservationStatus.completed,
};

/// Najmovi opreme za jedan dan.
Future<List<Reservation>> loadEquipmentRentals(ApiClient api, DateTime day) async {
  final page = await ReservationService(api).getPage(
    ReservationSearch(
      type: ReservationType.equipment,
      statuses: occupyingStatuses,
      from: day,
      to: day,
      orderByStartTime: true,
    ),
    pageSize: 100,
  );
  return page.items;
}

/// Pregled zauzetosti opreme za odabrani dan: ko je šta iznajmio, kada i koliko komada.
class EquipmentOccupancyDialog extends StatefulWidget {
  const EquipmentOccupancyDialog({super.key});

  @override
  State<EquipmentOccupancyDialog> createState() => _EquipmentOccupancyDialogState();
}

class _EquipmentOccupancyDialogState extends State<EquipmentOccupancyDialog> {
  DateTime _day = DateUtils.dateOnly(DateTime.now());
  late Future<List<Reservation>> _future;

  @override
  void initState() {
    super.initState();
    _future = loadEquipmentRentals(context.read<ApiClient>(), _day);
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked == null) return;
    setState(() {
      _day = picked;
      _future = loadEquipmentRentals(context.read<ApiClient>(), picked);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(tr.equipmentOccupancy)),
          IconButton(tooltip: tr.close, onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
        ],
      ),
      content: SizedBox(
        width: 720,
        height: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton.icon(
              onPressed: _pickDay,
              icon: const Icon(Icons.event),
              label: Text(Formatters.date(_day)),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Reservation>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    return Center(child: Text(error is ApiException ? error.message : tr.loadError));
                  }

                  final rentals = snapshot.data!;

                  if (rentals.isEmpty) {
                    return Center(child: Text(tr.noRentalsForDay));
                  }

                  final totals = <String, int>{};
                  for (final rental in rentals) {
                    totals[rental.itemName] = (totals[rental.itemName] ?? 0) + (rental.quantity ?? 0);
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in totals.entries)
                            Chip(label: Text(tr.piecesRented(entry.key, entry.value))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.separated(
                          itemCount: rentals.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final rental = rentals[index];

                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.kayaking_outlined),
                              title: Text('${rental.itemName} · × ${rental.quantity ?? 0}'),
                              subtitle: Text('${rental.periodLabel} · ${rental.userFullName}',
                                  style: theme.textTheme.bodySmall),
                              trailing: ReservationStatusChip(status: rental.status),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
