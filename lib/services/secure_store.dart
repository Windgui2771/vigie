import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stockage chiffré de l'appairage (adresse du serveur + jeton).
/// Rien n'est jamais écrit en clair ni envoyé ailleurs.
class SecureStore {
  SecureStore._();
  static const _storage = FlutterSecureStorage();
  static const _kUrl = 'base_url';
  static const _kToken = 'token';

  static Future<void> savePairing(String url, String token) async {
    await _storage.write(key: _kUrl, value: url);
    await _storage.write(key: _kToken, value: token);
  }

  static Future<({String url, String token})?> readPairing() async {
    final u = await _storage.read(key: _kUrl);
    final t = await _storage.read(key: _kToken);
    if (u == null || t == null || u.isEmpty || t.isEmpty) return null;
    return (url: u, token: t);
  }

  static Future<void> clear() async {
    await _storage.delete(key: _kUrl);
    await _storage.delete(key: _kToken);
  }
}
