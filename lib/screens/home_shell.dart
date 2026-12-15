import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../update_service.dart';
import 'dashboard_screen.dart';
import 'maison_screen.dart';
import 'actions_screen.dart';
import 'cheatsheet_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Tableau de bord', 'Maison', 'Actions', 'Pense-bête'];
  final _screens = const [DashboardScreen(), MaisonScreen(), ActionsScreen(), CheatsheetScreen()];

  Future<void> _checkUpdate() async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Recherche de mise à jour…')));
    try {
      final update = await UpdateService().check();
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      if (update == null) {
        messenger.showSnackBar(const SnackBar(content: Text('Vigie est à jour.')));
      } else {
        messenger.showSnackBar(SnackBar(content: Text('Version ${update.version} disponible — rouvre l’appli pour l’installer.')));
      }
    } catch (_) {
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(const SnackBar(content: Text('Vérification impossible pour le moment.')));
    }
  }

  Future<void> _changeServer() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Changer de serveur ?'),
        content: const Text('Tu devras ressaisir l’adresse et le jeton.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Changer')),
        ],
      ),
    );
    if (ok == true && mounted) await context.read<AppState>().unpair();
  }

  Future<void> _about() async {
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    showAboutDialog(
      context: context,
      applicationName: 'Vigie',
      applicationVersion: 'Version ${info.version}',
      applicationIcon: Icon(Icons.radar, color: VigieColors.primary),
      children: const [Text('Pilotage du homelab depuis le téléphone.')],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Icon(Icons.radar, color: VigieColors.primary, size: 22),
            const SizedBox(width: 8),
            Text(_titles[_index]),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'update') _checkUpdate();
              if (v == 'server') _changeServer();
              if (v == 'about') _about();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'update', child: Text('Rechercher une mise à jour')),
              PopupMenuItem(value: 'server', child: Text('Changer de serveur')),
              PopupMenuItem(value: 'about', child: Text('À propos')),
            ],
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.speed_outlined), selectedIcon: Icon(Icons.speed), label: 'Statut'),
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Maison'),
          NavigationDestination(icon: Icon(Icons.bolt_outlined), selectedIcon: Icon(Icons.bolt), label: 'Actions'),
          NavigationDestination(icon: Icon(Icons.sticky_note_2_outlined), selectedIcon: Icon(Icons.sticky_note_2), label: 'Pense-bête'),
        ],
      ),
    );
  }
}
