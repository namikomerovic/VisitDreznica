import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:visitdreznica_core/visitdreznica_core.dart';

import 'explore_item.dart';

/// Red s filterima ispod pretrage u Istraži.
/// Za sobe: datumi boravka, broj gostiju i tip sobe; za ostale vrste: tip ili kategorija.
class ExploreFilterBar extends StatefulWidget {
  const ExploreFilterBar({super.key, required this.type, required this.filters, required this.onChanged});

  final ItemType type;
  final ExploreFilters filters;
  final ValueChanged<ExploreFilters> onChanged;

  @override
  State<ExploreFilterBar> createState() => _ExploreFilterBarState();
}

class _ExploreFilterBarState extends State<ExploreFilterBar> {
  final Map<ItemType, Future<List<LookupItem>>> _types = {};

  static String _resource(ItemType type) => switch (type) {
        ItemType.room => 'RoomTypes',
        ItemType.equipment => 'EquipmentTypes',
        ItemType.activity => 'ActivityCategories',
        ItemType.place => 'PlaceTypes',
      };

  Future<List<LookupItem>> _typesFor(ItemType type) =>
      _types.putIfAbsent(type, () => LookupService(context.read<ApiClient>(), _resource(type)).getAll());

  String get _typeLabel => switch (widget.type) {
        ItemType.activity => tr.category,
        _ => tr.typeShort,
      };

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final filters = widget.filters;

    final range = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDateRange: filters.hasDates ? DateTimeRange(start: filters.checkIn!, end: filters.checkOut!) : null,
      helpText: tr.selectArrivalDeparture,
      saveText: tr.confirm,
    );

    if (range == null || !range.end.isAfter(range.start)) return;

    widget.onChanged(ExploreFilters(
      checkIn: range.start,
      checkOut: range.end,
      guests: filters.guests,
      typeId: filters.typeId,
    ));
  }

  Future<void> _pickGuests() async {
    final filters = widget.filters;
    final guests = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(tr.numberOfGuests, style: Theme.of(context).textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var count = 1; count <= 6; count++)
                    ChoiceChip(
                      label: Text('$count'),
                      selected: filters.guests == count,
                      onSelected: (_) => Navigator.pop(context, count),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (guests == null) return;
    widget.onChanged(ExploreFilters(
      checkIn: filters.checkIn,
      checkOut: filters.checkOut,
      guests: guests,
      typeId: filters.typeId,
    ));
  }

  Future<void> _pickType(List<LookupItem> types) async {
    final filters = widget.filters;
    final selected = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(tr.all),
              trailing: filters.typeId == null ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, -1),
            ),
            for (final type in types)
              ListTile(
                title: Text(type.name),
                trailing: filters.typeId == type.id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, type.id),
              ),
          ],
        ),
      ),
    );

    if (selected == null) return;
    widget.onChanged(ExploreFilters(
      checkIn: filters.checkIn,
      checkOut: filters.checkOut,
      guests: filters.guests,
      typeId: selected < 0 ? null : selected,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final filters = widget.filters;
    final isRoom = widget.type == ItemType.room;

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          if (isRoom) ...[
            _FilterChipButton(
              icon: Icons.date_range,
              label: filters.hasDates
                  ? '${Formatters.date(filters.checkIn!)} – ${Formatters.date(filters.checkOut!)}'
                  : tr.selectDates,
              active: filters.hasDates,
              onTap: _pickDates,
            ),
            const SizedBox(width: 8),
            _FilterChipButton(
              icon: Icons.people_outline,
              label: filters.guests == null ? tr.numberOfGuests : tr.guestsCount(filters.guests!),
              active: filters.guests != null,
              onTap: _pickGuests,
            ),
            const SizedBox(width: 8),
          ],
          FutureBuilder<List<LookupItem>>(
            future: _typesFor(widget.type),
            builder: (context, snapshot) {
              final types = snapshot.data ?? const <LookupItem>[];
              final selected = types.where((x) => x.id == filters.typeId).firstOrNull;

              return _FilterChipButton(
                icon: Icons.tune,
                label: selected?.name ?? _typeLabel,
                active: selected != null,
                onTap: types.isEmpty ? null : () => _pickType(types),
              );
            },
          ),
          if (!filters.isEmpty) ...[
            const SizedBox(width: 8),
            ActionChip(
              avatar: const Icon(Icons.close, size: 18),
              label: Text(tr.clearFilters),
              onPressed: () => widget.onChanged(const ExploreFilters()),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({required this.icon, required this.label, required this.active, required this.onTap});

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ActionChip(
      avatar: Icon(icon, size: 18, color: active ? scheme.onPrimaryContainer : null),
      label: Text(label),
      backgroundColor: active ? scheme.primaryContainer : null,
      side: active ? BorderSide(color: scheme.primary) : null,
      onPressed: onTap,
    );
  }
}
