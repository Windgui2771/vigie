import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import 'theme.dart';
import 'update_service.dart';

bool _checkedThisLaunch = false;

/// Vérifie une fois par lancement et propose la mise à jour le cas échéant.
Future<void> checkForUpdateOnce(BuildContext context) async {
  if (_checkedThisLaunch) return;
  _checkedThisLaunch = true;
  final service = UpdateService();
  try {
    final update = await service.check();
    if (update != null && context.mounted) await _showUpdateDialog(context, update, service);
  } catch (_) {
    // Vérification facultative : une erreur réseau ne gêne pas l'utilisation.
  }
}

Future<void> _showUpdateDialog(BuildContext context, AppUpdate update, UpdateService service) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UpdateDialog(update: update, service: service),
  );
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.update, required this.service});
  final AppUpdate update;
  final UpdateService service;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  double? _progress;
  String? _status;
  bool _running = false;

  Future<void> _install() async {
    final u = widget.update;
    if (u.apkUrl == null) {
      setState(() => _status = 'Cette version ne contient pas de fichier installable.');
      return;
    }
    setState(() {
      _running = true;
      _progress = 0;
      _status = 'Téléchargement…';
    });
    try {
      final file = await widget.service.downloadApk(u, (p) {
        if (mounted) {
          setState(() {
            _progress = p;
            _status = 'Téléchargement… ${(p * 100).round()} %';
          });
        }
      });
      if (!mounted) return;
      setState(() {
        _progress = 1;
        _status = 'Ouverture de l’installeur Android…';
      });
      final result = await OpenFilex.open(file.path, type: 'application/vnd.android.package-archive');
      if (!mounted) return;
      if (result.type != ResultType.done) {
        setState(() {
          _status = 'Impossible d’ouvrir l’installeur : ${result.message}';
          _running = false;
        });
      } else {
        setState(() {
          _status = 'Confirme l’installation sur l’écran d’Android.';
          _running = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = 'La mise à jour a échoué : $e';
          _running = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.update;
    final notes = u.notes.trim();
    return AlertDialog(
      title: Text('Version ${u.version} disponible'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (notes.isNotEmpty) Text(notes, style: TextStyle(color: VigieColors.textMuted)),
            if (_progress != null) ...[const SizedBox(height: 16), LinearProgressIndicator(value: _progress)],
            if (_status != null) ...[const SizedBox(height: 10), Text(_status!)],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _running ? null : () => Navigator.of(context).pop(), child: const Text('Plus tard')),
        if (widget.service.canInstall)
          FilledButton(onPressed: _running ? null : _install, child: const Text('Mettre à jour')),
      ],
    );
  }
}
