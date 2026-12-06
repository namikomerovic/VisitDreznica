import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:visitdreznica_core/visitdreznica_core.dart';

import '../../widgets/paged_table.dart';
import '../../widgets/reservation_status_chip.dart';
import '../reservations/reservation_details_dialog.dart';

/// Historija rezervacija jednog korisnika (u formi korisnika).
class UserReservationsSection extends StatefulWidget {
  const UserReservationsSection({super.key, required this.userId});

  final int userId;

  @override
  State<UserReservationsSection> createState() => _UserReservationsSectionState();
}

class _UserReservationsSectionState extends State<UserReservationsSection> {
  final _tableKey = GlobalKey<PagedTableState<Reservation>>();
  late final ReservationService _service;

  @override
  void initState() {
    super.initState();
    _service = ReservationService(context.read<ApiClient>());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr.reservationHistory, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        SizedBox(
          height: 380,
          child: PagedTable<Reservation>(
            key: _tableKey,
            load: (page, pageSize) => _service.getPage(
              ReservationSearch(userId: widget.userId),
              page: page,
              pageSize: pageSize,
            ),
            onRowTap: (reservation) => showReservationDetailsDialog(
              context,
              reservation.id,
              onChanged: () => _tableKey.currentState?.reload(),
            ),
            emptyText: tr.noReservationsYet,
            columns: [
              PagedColumn(header: tr.type, flex: 2, cell: (r) => Text(r.type.label)),
              PagedColumn(header: tr.item, flex: 4, cell: (r) => Text(r.itemName, overflow: TextOverflow.ellipsis)),
              PagedColumn(header: tr.period, flex: 4, cell: (r) => Text(r.periodLabel)),
              PagedColumn(
                header: tr.amount,
                width: 110,
                alignEnd: true,
                cell: (r) => Text(Formatters.money(r.totalPrice)),
              ),
              PagedColumn(
                header: tr.status,
                width: 130,
                alignEnd: true,
                cell: (r) => ReservationStatusChip(status: r.status),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
