import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:visitdreznica_core/visitdreznica_core.dart';

/// Pretraga adrese (npr. "Donja Drežnica") koja vraća lokaciju za kartu.
class AddressSearchField extends StatefulWidget {
  const AddressSearchField({super.key, required this.onSelected});

  final void Function(LatLng point, String displayName) onSelected;

  @override
  State<AddressSearchField> createState() => _AddressSearchFieldState();
}

class _AddressSearchFieldState extends State<AddressSearchField> {
  final _controller = TextEditingController();
  bool _searching = false;
  String? _error;
  List<GeocodingResult> _results = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _controller.text.trim();

    if (query.length < 3) {
      setState(() => _error = tr.addressSearchMinLength);
      return;
    }

    setState(() {
      _searching = true;
      _error = null;
      _results = [];
    });

    try {
      final results = await PlaceService(context.read<ApiClient>()).geocode(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        if (results.isEmpty) _error = tr.addressNotFound;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _select(GeocodingResult result) {
    widget.onSelected(LatLng(result.latitude, result.longitude), result.displayName);
    setState(() => _results = []);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: InputDecoration(
            labelText: tr.searchAddress,
            hintText: tr.addressExample,
            border: const OutlineInputBorder(),
            errorText: _error,
            prefixIcon: const Icon(Icons.travel_explore),
            suffixIcon: _searching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : IconButton(tooltip: tr.search, onPressed: _search, icon: const Icon(Icons.search)),
          ),
        ),
        if (_results.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(top: 4),
            child: Column(
              children: [
                for (final result in _results)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(result.displayName, maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => _select(result),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Text(tr.addressSearchHint, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
