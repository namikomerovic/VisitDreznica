import 'package:flutter/material.dart';
import 'package:visitdreznica_core/visitdreznica_core.dart';

/// Red čipova za filtriranje po vrsti: "Sve" + po jedan čip za svaku vrijednost.
class TypeFilterChips<T> extends StatelessWidget {
  const TypeFilterChips({
    super.key,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
  });

  final List<T> values;
  final String Function(T value) labelOf;
  final T? selected;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          ChoiceChip(
            label: Text(tr.all),
            selected: selected == null,
            onSelected: (_) => onSelected(null),
          ),
          for (final value in values) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(labelOf(value)),
              selected: selected == value,
              onSelected: (_) => onSelected(value),
            ),
          ],
        ],
      ),
    );
  }
}
