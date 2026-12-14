import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class ActionsScreen extends StatefulWidget {
  const ActionsScreen({super.key});

  @override
  State<ActionsScreen> createState() => _ActionsScreenState();
}

class _ActionsScreenState extends State<ActionsScreen> {
  List<ContainerInfo> _containers = const [];
  bool _loading = true;
  String? _error;
  String? _busy; // nom du conteneur en cours d'action

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<AppState>().api;
    if (api == null) return;
    try {
      final list = await api.containers();
      if (!mounted) return;
      setState(() {
        _containers = list;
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

  Future<void> _run(ContainerInfo c, String action) async {
    const labels = {'start': 'Démarrer', 'stop': 'Arrêter', 'restart': 'Redémarrer'};
    if (action != 'start') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('${labels[action]} ${c.name} ?'),
          content: Text(action == 'stop'
              ? 'Le conteneur sera arrêté.'
              : 'Le conteneur sera redémarré (bref arrêt).'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(labels[action]!)),
          ],
        ),
      );
      if (ok != true) return;
    }
    final api = context.read<AppState>().api;
    if (api == null) return;
    setState(() => _busy = c.name);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await api.containerAction(c.name, action);
      messenger.showSnackBar(SnackBar(content: Text('${labels[action]} : ${c.name} ✓')));
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Échec : $e')));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _containers.isEmpty) return ErrorRetry(message: _error!, onRetry: _load);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _containers.length,
        itemBuilder: (_, i) => _ContainerTile(
          container: _containers[i],
          busy: _busy == _containers[i].name,
          onAction: _run,
        ),
      ),
    );
  }
}

class _ContainerTile extends StatelessWidget {
  const _ContainerTile({required this.container, required this.busy, required this.onAction});
  final ContainerInfo container;
  final bool busy;
  final Future<void> Function(ContainerInfo, String) onAction;

  @override
  Widget build(BuildContext context) {
    final c = container;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.running ? VigieColors.success : VigieColors.textMuted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(c.status, style: TextStyle(color: VigieColors.textMuted, fontSize: 12), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (busy)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (c.running) ...[
              IconButton(
                tooltip: 'Redémarrer',
                icon: const Icon(Icons.restart_alt),
                color: VigieColors.primary,
                onPressed: () => onAction(c, 'restart'),
              ),
              IconButton(
                tooltip: 'Arrêter',
                icon: const Icon(Icons.stop_circle_outlined),
                color: VigieColors.danger,
                onPressed: () => onAction(c, 'stop'),
              ),
            ] else
              IconButton(
                tooltip: 'Démarrer',
                icon: const Icon(Icons.play_circle_outline),
                color: VigieColors.success,
                onPressed: () => onAction(c, 'start'),
              ),
          ],
        ),
      ),
    );
  }
}
