import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class CheatsheetScreen extends StatefulWidget {
  const CheatsheetScreen({super.key});

  @override
  State<CheatsheetScreen> createState() => _CheatsheetScreenState();
}

class _CheatsheetScreenState extends State<CheatsheetScreen> {
  List<CheatItem> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<AppState>().api;
    if (api == null) return;
    try {
      final items = await api.cheatsheet();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _persist() async {
    final api = context.read<AppState>().api;
    if (api == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await api.saveCheatsheet(_items);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Enregistrement impossible : $e')));
    }
  }

  void _copy(String command) {
    Clipboard.setData(ClipboardData(text: command));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Commande copiée.')));
  }

  Future<void> _edit({CheatItem? existing}) async {
    final result = await showDialog<CheatItem>(
      context: context,
      builder: (_) => _EditDialog(item: existing),
    );
    if (result == null) return;
    setState(() {
      if (existing == null) {
        _items.add(result);
      } else {
        existing
          ..title = result.title
          ..command = result.command
          ..note = result.note;
      }
    });
    await _persist();
  }

  Future<void> _delete(CheatItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text(item.title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _items.remove(item));
    await _persist();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(),
        child: const Icon(Icons.add),
      ),
      body: Builder(
        builder: (_) {
          if (_loading) return const Center(child: CircularProgressIndicator());
          if (_error != null && _items.isEmpty) return ErrorRetry(message: _error!, onRetry: _load);
          if (_items.isEmpty) {
            return Center(child: Text('Aucune commande. Appuie sur +', style: TextStyle(color: VigieColors.textMuted)));
          }
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 88),
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final it = _items[i];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(it.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                            IconButton(icon: const Icon(Icons.copy, size: 20), tooltip: 'Copier', onPressed: () => _copy(it.command)),
                            IconButton(icon: const Icon(Icons.edit, size: 20), tooltip: 'Modifier', onPressed: () => _edit(existing: it)),
                            IconButton(icon: Icon(Icons.delete_outline, size: 20, color: VigieColors.danger), tooltip: 'Supprimer', onPressed: () => _delete(it)),
                          ],
                        ),
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 4, right: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: VigieColors.surfaceRaised,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: SelectableText(
                            it.command,
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                          ),
                        ),
                        if (it.note.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(it.note, style: TextStyle(color: VigieColors.textMuted, fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({this.item});
  final CheatItem? item;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final TextEditingController _title = TextEditingController(text: widget.item?.title ?? '');
  late final TextEditingController _command = TextEditingController(text: widget.item?.command ?? '');
  late final TextEditingController _note = TextEditingController(text: widget.item?.note ?? '');

  @override
  void dispose() {
    _title.dispose();
    _command.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    final command = _command.text.trim();
    if (title.isEmpty || command.isEmpty) return;
    Navigator.pop(
      context,
      CheatItem(
        id: widget.item?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        command: command,
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? 'Nouvelle commande' : 'Modifier'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _title, decoration: const InputDecoration(labelText: 'Titre')),
            const SizedBox(height: 12),
            TextField(
              controller: _command,
              maxLines: 3,
              minLines: 1,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: const InputDecoration(labelText: 'Commande'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _note, decoration: const InputDecoration(labelText: 'Note (facultatif)')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(onPressed: _save, child: const Text('Enregistrer')),
      ],
    );
  }
}
