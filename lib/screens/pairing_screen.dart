import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../config.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Premier lancement : saisie de l'adresse du serveur et du jeton.
/// Ces valeurs restent sur le téléphone (coffre chiffré), jamais ailleurs.
class PairingScreen extends StatefulWidget {
  const PairingScreen({super.key});

  @override
  State<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends State<PairingScreen> {
  final _url = TextEditingController();
  final _token = TextEditingController();
  bool _busy = false;
  bool _hideToken = true;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    super.dispose();
  }

  String _normalizeUrl(String raw) {
    var u = raw.trim();
    if (u.isEmpty) return u;
    if (!u.startsWith('http://') && !u.startsWith('https://')) u = 'https://$u';
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  Future<void> _connect() async {
    final url = _normalizeUrl(_url.text);
    final token = _token.text.trim();
    if (url.isEmpty || token.isEmpty) {
      setState(() => _error = 'Renseigne l’adresse du serveur et le jeton.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await VigieApi(url, token).verify();
      if (!mounted) return;
      await context.read<AppState>().pair(url, token);
    } on ApiException catch (e) {
      setState(() => _error = e.code == 401 ? 'Jeton refusé : vérifie le jeton.' : e.message);
    } catch (_) {
      setState(() => _error = 'Serveur injoignable : vérifie l’adresse et ta connexion.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.radar, size: 64, color: VigieColors.primary),
                const SizedBox(height: 12),
                Text(AppConfig.appName,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Connexion à ton serveur',
                    textAlign: TextAlign.center, style: TextStyle(color: VigieColors.textMuted)),
                const SizedBox(height: 28),
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Adresse du serveur',
                    hintText: 'https://vigie.mondomaine.fr',
                    prefixIcon: Icon(Icons.dns),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _token,
                  obscureText: _hideToken,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'Jeton',
                    prefixIcon: const Icon(Icons.key),
                    suffixIcon: IconButton(
                      icon: Icon(_hideToken ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _hideToken = !_hideToken),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: TextStyle(color: VigieColors.danger)),
                ],
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: _busy ? null : _connect,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: _busy
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Connecter'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
