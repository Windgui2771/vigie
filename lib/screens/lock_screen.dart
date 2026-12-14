import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Écran de verrouillage : l'appairage existe, l'empreinte déverrouille.
class LockScreen extends StatelessWidget {
  const LockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.radar, size: 64, color: VigieColors.primary),
                const SizedBox(height: 16),
                Text(AppConfig.appName, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text('Déverrouille avec ton empreinte.',
                    textAlign: TextAlign.center, style: TextStyle(color: VigieColors.textMuted)),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: state.unlock,
                  icon: const Icon(Icons.fingerprint, size: 28),
                  label: const Text('Déverrouiller'),
                  style: FilledButton.styleFrom(minimumSize: const Size(220, 52)),
                ),
                const SizedBox(height: 12),
                TextButton(onPressed: state.unpair, child: const Text('Changer de serveur')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
