import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'config.dart';

/// Une version publiée plus récente que celle installée.
class AppUpdate {
  AppUpdate({required this.version, required this.notes, required this.apkUrl, required this.sha256});
  final String version;
  final String notes;
  final String? apkUrl;
  final String? sha256;
}

/// Recherche et téléchargement des mises à jour publiées sur GitHub.
///
/// L'installation se fait ensuite via l'installeur Android standard
/// (ouverture de l'APK), même chemin qu'une installation manuelle.
/// L'APK n'est ouvert que si son empreinte SHA-256 correspond à celle
/// publiée dans `SHA256SUMS` ; Android vérifie en plus la signature.
class UpdateService {
  UpdateService({http.Client? client}) : _http = client ?? http.Client();
  final http.Client _http;

  Future<String> currentVersion() async => (await PackageInfo.fromPlatform()).version;

  bool get canInstall => !kIsWeb && Platform.isAndroid;

  Future<AppUpdate?> check() async {
    final response = await _http.get(
      Uri.parse('https://api.github.com/repos/${AppConfig.updateRepository}/releases/latest'),
      headers: {'Accept': 'application/vnd.github+json'},
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return null;

    final release = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final version = (release['tag_name'] ?? '').toString().replaceFirst(RegExp('^v'), '');
    if (!isNewer(version, await currentVersion())) return null;

    final assets = [for (final a in (release['assets'] as List? ?? const [])) Map<String, dynamic>.from(a as Map)];
    String? urlFor(bool Function(String) match) {
      for (final a in assets) {
        if (match((a['name'] ?? '').toString())) return a['browser_download_url']?.toString();
      }
      return null;
    }

    String? apkName;
    for (final a in assets) {
      final name = (a['name'] ?? '').toString();
      if (name.endsWith('.apk')) apkName = name;
    }

    String? sha;
    final sumsUrl = urlFor((n) => n == 'SHA256SUMS');
    if (apkName != null && sumsUrl != null) {
      final sums = await _http.get(Uri.parse(sumsUrl)).timeout(const Duration(seconds: 15));
      if (sums.statusCode == 200) sha = checksumFor(utf8.decode(sums.bodyBytes), apkName);
    }

    return AppUpdate(
      version: version,
      notes: (release['body'] ?? '').toString(),
      apkUrl: apkName == null ? null : urlFor((n) => n == apkName),
      sha256: sha,
    );
  }

  /// Télécharge l'APK, vérifie son empreinte, et renvoie le fichier local.
  /// [onProgress] reçoit une valeur entre 0 et 1 (si la taille est connue).
  Future<File> downloadApk(AppUpdate update, void Function(double)? onProgress) async {
    if (update.apkUrl == null) throw Exception('Aucun fichier à télécharger.');
    final request = http.Request('GET', Uri.parse(update.apkUrl!));
    final response = await _http.send(request).timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) {
      throw Exception('Téléchargement impossible (${response.statusCode}).');
    }
    final total = response.contentLength ?? 0;
    final chunks = <int>[];
    var received = 0;
    await for (final chunk in response.stream) {
      chunks.addAll(chunk);
      received += chunk.length;
      if (total > 0 && onProgress != null) onProgress(received / total);
    }
    final bytes = Uint8List.fromList(chunks);

    if (update.sha256 != null) {
      final digest = sha256.convert(bytes).toString().toLowerCase();
      if (digest != update.sha256!.toLowerCase()) {
        throw Exception('Empreinte du fichier invalide — installation annulée.');
      }
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${AppConfig.apkPrefix}-${update.version}.apk');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// « 1.10.0 » est plus récent que « 1.9.3 » ; les suffixes sont ignorés.
  static bool isNewer(String candidate, String current) {
    List<int> parts(String v) => [for (final p in v.split(RegExp(r'[.+-]')).take(3)) int.tryParse(p) ?? 0];
    final a = parts(candidate);
    final b = parts(current);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }

  /// Empreinte d'un fichier dans un `SHA256SUMS` (format de `sha256sum`).
  static String? checksumFor(String sums, String file) {
    for (final line in const LineSplitter().convert(sums)) {
      final m = RegExp(r'^([0-9a-fA-F]{64})\s+\*?(.+)$').firstMatch(line.trim());
      if (m != null && m.group(2) == file) return m.group(1)!.toLowerCase();
    }
    return null;
  }
}
