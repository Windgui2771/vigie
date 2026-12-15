import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// Onglet Maison : sondes, consommation, capteurs, et pilotage des
/// lumières, prises et automatisations via Home Assistant.
class MaisonScreen extends StatefulWidget {
  const MaisonScreen({super.key});

  @override
  State<MaisonScreen> createState() => _MaisonScreenState();
}

class _MaisonScreenState extends State<MaisonScreen> {
  HomeData? _data;
  String? _error;
  bool _loading = true;
  final Set<String> _busy = {};
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final api = context.read<AppState>().api;
    if (api == null) return;
    if (!silent && _data == null) setState(() => _loading = true);
    try {
      final d = await api.home();
      if (!mounted) return;
      setState(() {
        _data = d;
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

  Future<void> _toggle(HomeEntity e) async {
    if (!e.available || _busy.contains(e.id)) return;
    final api = context.read<AppState>().api;
    if (api == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final previous = e.state;
    setState(() {
      _busy.add(e.id);
      e.state = e.isOn ? 'off' : 'on'; // retour visuel immédiat
    });
    try {
      final now = await api.toggleHome(e.id);
      if (mounted) setState(() => e.state = now);
    } catch (err) {
      if (mounted) setState(() => e.state = previous);
      messenger.showSnackBar(SnackBar(content: Text('Échec : $err')));
    } finally {
      if (mounted) setState(() => _busy.remove(e.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) return const Center(child: CircularProgressIndicator());
    if (_error != null && _data == null) return ErrorRetry(message: _error!, onRetry: _load);
    final d = _data!;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          if (d.rooms.isNotEmpty)
            SectionCard(
              title: 'Températures',
              child: Column(children: [for (final r in d.rooms) _RoomRow(room: r)]),
            ),
          if (d.power.isNotEmpty)
            SectionCard(
              title: 'Consommation',
              child: Column(children: [for (final p in d.power) _PowerRow(item: p)]),
            ),
          if (d.lights.isNotEmpty)
            SectionCard(
              title: 'Lumières',
              trailing: _countOn(d.lights),
              child: _TileGrid(
                items: d.lights,
                busy: _busy,
                icon: Icons.lightbulb,
                onTap: _toggle,
              ),
            ),
          if (d.outlets.isNotEmpty)
            SectionCard(
              title: 'Prises',
              trailing: _countOn(d.outlets),
              child: _TileGrid(
                items: d.outlets,
                busy: _busy,
                icon: Icons.power,
                onTap: _toggle,
              ),
            ),
          if (d.cameras.isNotEmpty)
            SectionCard(
              title: 'Caméras',
              trailing: Text('à la demande', style: TextStyle(color: VigieColors.textMuted, fontSize: 12)),
              child: Column(
                children: [for (final c in d.cameras) _CameraCard(key: ValueKey(c.id), camera: c)],
              ),
            ),
          if (d.alerts.isNotEmpty)
            SectionCard(
              title: 'Capteurs',
              child: Column(children: [for (final a in d.alerts) _AlertRow(entity: a)]),
            ),
          if (d.automations.isNotEmpty)
            SectionCard(
              title: 'Automatisations',
              child: Column(
                children: [
                  for (final a in d.automations)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(a.name),
                      value: a.isOn,
                      onChanged: (!a.available || _busy.contains(a.id)) ? null : (_) => _toggle(a),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _countOn(List<HomeEntity> l) {
    final on = l.where((e) => e.isOn).length;
    return Text('$on allumée${on > 1 ? 's' : ''}', style: TextStyle(color: VigieColors.textMuted, fontSize: 12));
  }
}

/// Une caméra : l'instantané n'est chargé que sur demande (piles préservées).
class _CameraCard extends StatefulWidget {
  const _CameraCard({super.key, required this.camera});
  final HomeEntity camera;

  @override
  State<_CameraCard> createState() => _CameraCardState();
}

class _CameraCardState extends State<_CameraCard> {
  Uint8List? _bytes;
  bool _loading = false;
  String? _error;
  DateTime? _at;

  Future<void> _fetch() async {
    final api = context.read<AppState>().api;
    if (api == null || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final b = await api.cameraSnapshot(widget.camera.id);
      if (!mounted) return;
      setState(() {
        _bytes = b;
        _at = DateTime.now();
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

  void _fullscreen() {
    final bytes = _bytes;
    if (bytes == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text(widget.camera.name)),
        body: Center(child: InteractiveViewer(maxScale: 5, child: Image.memory(bytes))),
      ),
    ));
  }

  String _hhmmss(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = widget.camera;
    final avail = c.available;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.videocam, color: avail ? VigieColors.primary : VigieColors.textMuted, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name, style: TextStyle(color: avail ? VigieColors.text : VigieColors.textMuted, fontWeight: FontWeight.w600)),
                    Text(
                      !avail ? 'Indisponible' : (_at != null ? 'Image de ${_hhmmss(_at!)}' : 'Appuie pour voir'),
                      style: TextStyle(color: VigieColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (avail)
                _loading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : IconButton(
                        tooltip: _bytes == null ? 'Voir' : 'Rafraîchir',
                        icon: Icon(_bytes == null ? Icons.visibility : Icons.refresh),
                        onPressed: _fetch,
                      ),
            ],
          ),
          if (_loading && _bytes == null)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 30),
              child: Text('Réveil de la caméra… (jusqu’à 10 s sur batterie)',
                  style: TextStyle(color: VigieColors.textMuted, fontSize: 12)),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 30),
              child: Text(_error!, style: TextStyle(color: VigieColors.danger, fontSize: 12)),
            ),
          if (_bytes != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GestureDetector(
                onTap: _fullscreen,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.memory(_bytes!, fit: BoxFit.cover, gaplessPlayback: true),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.items, required this.busy, required this.icon, required this.onTap});
  final List<HomeEntity> items;
  final Set<String> busy;
  final IconData icon;
  final Future<void> Function(HomeEntity) onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = (constraints.maxWidth - 10) / 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final e in items)
            SizedBox(width: w, child: _Tile(entity: e, busy: busy.contains(e.id), icon: icon, onTap: () => onTap(e))),
        ],
      );
    });
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.entity, required this.busy, required this.icon, required this.onTap});
  final HomeEntity entity;
  final bool busy;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final on = entity.isOn;
    final avail = entity.available;
    final bg = !avail
        ? VigieColors.surfaceRaised.withValues(alpha: 0.4)
        : (on ? VigieColors.gold.withValues(alpha: 0.18) : VigieColors.surfaceRaised);
    final fg = !avail ? VigieColors.textMuted : (on ? VigieColors.gold : VigieColors.text);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: avail && !busy ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(icon, color: fg, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entity.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13)),
                    Text(!avail ? 'Indisponible' : (on ? 'Allumé' : 'Éteint'),
                        style: TextStyle(color: VigieColors.textMuted, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({required this.room});
  final Room room;

  @override
  Widget build(BuildContext context) {
    final name = room.name.replaceAll('_', ' ').replaceFirst(RegExp(r'^Sonde '), '');
    final lowBattery = room.battery != null && room.battery! < 20;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(Icons.thermostat, color: VigieColors.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(name, style: TextStyle(color: VigieColors.text))),
          if (lowBattery) ...[
            Icon(Icons.battery_alert, color: VigieColors.danger, size: 18),
            const SizedBox(width: 6),
          ],
          if (room.humidity != null) ...[
            Icon(Icons.water_drop_outlined, color: VigieColors.textMuted, size: 16),
            Text(' ${room.humidity!.round()} %', style: TextStyle(color: VigieColors.textMuted, fontSize: 13)),
            const SizedBox(width: 12),
          ],
          Text('${room.temperature.toStringAsFixed(1)} ${room.unit}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }
}

class _PowerRow extends StatelessWidget {
  const _PowerRow({required this.item});
  final PowerItem item;

  @override
  Widget build(BuildContext context) {
    final kw = item.unit == 'W' && item.value >= 1000;
    final value = kw ? '${(item.value / 1000).toStringAsFixed(2)} kW' : '${item.value.toStringAsFixed(item.value < 10 ? 1 : 0)} ${item.unit}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(Icons.bolt, color: VigieColors.gold, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(item.name, style: TextStyle(color: VigieColors.text))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.entity});
  final HomeEntity entity;

  static String label(String? dc, String state) {
    if (state == 'unavailable' || state == 'unknown') return 'Indisponible';
    final on = state == 'on';
    switch (dc) {
      case 'door':
      case 'window':
      case 'opening':
      case 'garage_door':
        return on ? 'Ouvert' : 'Fermé';
      case 'motion':
      case 'occupancy':
        return on ? 'Présence' : 'Calme';
      case 'vibration':
        return on ? 'Vibration' : 'Calme';
      case 'moisture':
        return on ? 'Fuite !' : 'Sec';
      case 'smoke':
        return on ? 'Fumée !' : 'OK';
      case 'gas':
        return on ? 'Gaz !' : 'OK';
      case 'tamper':
        return on ? 'Manipulé !' : 'OK';
    }
    return on ? 'Actif' : 'Inactif';
  }

  @override
  Widget build(BuildContext context) {
    final avail = entity.available;
    final color = !avail ? VigieColors.textMuted : (entity.isOn ? VigieColors.gold : VigieColors.success);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
          const SizedBox(width: 12),
          Expanded(child: Text(entity.name, style: TextStyle(color: VigieColors.text))),
          Text(label(entity.deviceClass, entity.state), style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
