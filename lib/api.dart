import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'models.dart';

class ApiException implements Exception {
  ApiException(this.code, this.message);
  final int code;
  final String message;
  @override
  String toString() => message;
}

/// Client du backend Vigie. Toutes les requêtes portent le jeton Bearer.
class VigieApi {
  VigieApi(this.baseUrl, this.token, {http.Client? client}) : _http = client ?? http.Client();

  final String baseUrl;
  final String token;
  final http.Client _http;

  Uri _u(String p) => Uri.parse('$baseUrl$p');
  Map<String, String> get _auth => {'Authorization': 'Bearer $token'};

  Future<Map<String, dynamic>> _getJson(String path) async {
    final r = await _http.get(_u(path), headers: _auth).timeout(const Duration(seconds: 20));
    if (r.statusCode == 401) throw ApiException(401, 'Jeton refusé par le serveur.');
    if (r.statusCode != 200) throw ApiException(r.statusCode, _error(r));
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }

  /// Test de vie (sans authentification).
  Future<bool> ping() async {
    try {
      final r = await _http.get(_u('/api/health')).timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Vérifie que l'URL ET le jeton sont bons (utilisé à l'appairage).
  Future<void> verify() async => _getJson('/api/status');

  Future<ServerStatus> status() async => ServerStatus.fromJson(await _getJson('/api/status'));

  Future<List<ContainerInfo>> containers() async {
    final j = await _getJson('/api/containers');
    return [for (final c in (j['containers'] as List? ?? const [])) ContainerInfo.fromJson(c as Map<String, dynamic>)];
  }

  Future<void> containerAction(String id, String action) async {
    final r = await _http
        .post(_u('/api/containers/action'),
            headers: {..._auth, 'Content-Type': 'application/json'}, body: jsonEncode({'id': id, 'action': action}))
        .timeout(const Duration(seconds: 40));
    if (r.statusCode != 200) throw ApiException(r.statusCode, _error(r));
  }

  Future<List<CheatItem>> cheatsheet() async {
    final j = await _getJson('/api/cheatsheet');
    return [for (final c in (j['items'] as List? ?? const [])) CheatItem.fromJson(c as Map<String, dynamic>)];
  }

  Future<void> saveCheatsheet(List<CheatItem> items) async {
    final r = await _http
        .put(_u('/api/cheatsheet'),
            headers: {..._auth, 'Content-Type': 'application/json'},
            body: jsonEncode({'items': [for (final i in items) i.toJson()]}))
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw ApiException(r.statusCode, 'Échec de l’enregistrement.');
  }

  Future<HomeData> home() async => HomeData.fromJson(await _getJson('/api/home'));

  /// Instantané JPEG d'une caméra (peut prendre ~10 s pour une caméra sur batterie).
  Future<Uint8List> cameraSnapshot(String id) async {
    final r = await _http
        .get(_u('/api/home/camera?id=${Uri.encodeQueryComponent(id)}'), headers: _auth)
        .timeout(const Duration(seconds: 35));
    if (r.statusCode != 200) throw ApiException(r.statusCode, _error(r));
    return r.bodyBytes;
  }

  /// Bascule une lumière, une prise ou une automatisation ; renvoie le nouvel état.
  Future<String> toggleHome(String id) async {
    final r = await _http
        .post(_u('/api/home/toggle'), headers: {..._auth, 'Content-Type': 'application/json'}, body: jsonEncode({'id': id}))
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw ApiException(r.statusCode, _error(r));
    return (jsonDecode(utf8.decode(r.bodyBytes))['state'] ?? '').toString();
  }

  /// État de l'accès sudo temporaire de Claude.
  Future<Map<String, dynamic>> sudoState() async => _getJson('/api/sudo');

  /// Demande l'ouverture : la validation se fait sur Telegram (bouton du bot).
  Future<void> sudoRequest(int minutes) => _postSudo({'action': 'demander', 'minutes': minutes});

  /// Ferme l'accès immédiatement (effectif dans la minute).
  Future<void> sudoClose() => _postSudo({'action': 'fermer'});

  Future<void> _postSudo(Map<String, dynamic> body) async {
    final r = await _http
        .post(_u('/api/sudo'), headers: {..._auth, 'Content-Type': 'application/json'}, body: jsonEncode(body))
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw ApiException(r.statusCode, _error(r));
  }

  String _error(http.Response r) {
    try {
      return (jsonDecode(utf8.decode(r.bodyBytes))['error'] ?? 'Erreur ${r.statusCode}').toString();
    } catch (_) {
      return 'Erreur ${r.statusCode}';
    }
  }
}
