import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  ServerStatus? _status;
  List<ContainerInfo> _containers = const [];
  String? _error;
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final api = context.read<AppState>().api;
    if (api == null) return;
    if (!silent) setState(() => _loading = true);
    try {
      final results = await Future.wait([api.status(), api.containers()]);
      if (!mounted) return;
      setState(() {
        _status = results[0] as ServerStatus;
        _containers = results[1] as List<ContainerInfo>;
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

  @override
  Widget build(BuildContext context) {
    if (_loading && _status == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _status == null) {
      return ErrorRetry(message: _error!, onRetry: _load);
    }
    final s = _status!;
    final running = _containers.where((c) => c.running).length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          SectionCard(
            title: s.host,
            trailing: Text('en ligne depuis ${formatUptime(s.uptimeSec)}', style: TextStyle(color: VigieColors.textMuted, fontSize: 12)),
            child: Row(
              children: [
                _Metric(label: 'Charge 1 min', value: s.load.isNotEmpty ? s.load[0].toStringAsFixed(2) : '—'),
                _Metric(label: 'Charge 15 min', value: s.load.length > 2 ? s.load[2].toStringAsFixed(2) : '—'),
                _Metric(label: 'Cœurs', value: '${s.cpuCount}'),
              ],
            ),
          ),
          SectionCard(
            title: 'Mémoire',
            child: UsageBar(
              label: 'RAM',
              pct: s.memUsedPct,
              detail: '${formatBytes(s.memUsed)} / ${formatBytes(s.memTotal)}',
            ),
          ),
          SectionCard(
            title: 'Conteneurs',
            trailing: Text('$running / ${_containers.length} actifs', style: TextStyle(color: VigieColors.textMuted, fontSize: 12)),
            child: Row(
              children: [
                _Metric(label: 'Actifs', value: '$running', color: VigieColors.success),
                _Metric(label: 'Arrêtés', value: '${_containers.length - running}', color: VigieColors.textMuted),
              ],
            ),
          ),
          SectionCard(
            title: 'Stockage',
            child: Column(
              children: [
                for (final d in s.disks)
                  UsageBar(
                    label: d.mount,
                    pct: d.usePct,
                    detail: '${formatBytes(d.used)} / ${formatBytes(d.size)}',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color ?? VigieColors.text)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12, color: VigieColors.textMuted)),
        ],
      ),
    );
  }
}
