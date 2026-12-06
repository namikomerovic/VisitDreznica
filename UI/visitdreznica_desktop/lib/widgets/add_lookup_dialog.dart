import 'package:flutter/material.dart';
import 'package:visitdreznica_core/visitdreznica_core.dart';

/// Dodavanje nove stavke šifarnika (npr. tipa sobe) bez napuštanja forme.
/// Vraća naziv dodane stavke ili null ako je korisnik odustao.
Future<String?> showAddLookupDialog(BuildContext context, {required String title, required LookupService service}) =>
    showDialog<String>(context: context, builder: (_) => _AddLookupDialog(title: title, service: service));

class _AddLookupDialog extends StatefulWidget {
  const _AddLookupDialog({required this.title, required this.service});

  final String title;
  final LookupService service;

  @override
  State<_AddLookupDialog> createState() => _AddLookupDialogState();
}

class _AddLookupDialogState extends State<_AddLookupDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final name = _name.text.trim();
      final description = _description.text.trim();
      await widget.service.insert(name: name, description: description.isEmpty ? null : description);
      if (mounted) Navigator.pop(context, name);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(widget.title)),
          IconButton(tooltip: tr.close, onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(labelText: tr.nameRequired, border: const OutlineInputBorder()),
                validator: (value) => validateLength(value, 2, 100, tr.nameLength2to100),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLength: 300,
                decoration: InputDecoration(labelText: tr.description, border: const OutlineInputBorder()),
              ),
              if (_error != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: Text(tr.cancel)),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(tr.save),
        ),
      ],
    );
  }
}
