import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../api.dart';
import '../services/secure_store.dart';

enum AppPhase { loading, pairing, locked, ready }

/// État global : appairage (adresse + jeton) et verrouillage par empreinte.
class AppState extends ChangeNotifier {
  AppPhase phase = AppPhase.loading;
  String? baseUrl;
  String? _token;
  VigieApi? api;

  final LocalAuthentication _auth = LocalAuthentication();
  bool _unlocking = false;

  Future<void> init() async {
    final p = await SecureStore.readPairing();
    if (p == null) {
      phase = AppPhase.pairing;
      notifyListeners();
      return;
    }
    baseUrl = p.url;
    _token = p.token;
    api = VigieApi(p.url, p.token);
    phase = AppPhase.locked;
    notifyListeners();
    await unlock();
  }

  Future<void> pair(String url, String token) async {
    await SecureStore.savePairing(url, token);
    baseUrl = url;
    _token = token;
    api = VigieApi(url, token);
    phase = AppPhase.ready;
    notifyListeners();
  }

  Future<void> unpair() async {
    await SecureStore.clear();
    baseUrl = null;
    _token = null;
    api = null;
    phase = AppPhase.pairing;
    notifyListeners();
  }

  void lock() {
    if (phase == AppPhase.ready) {
      phase = AppPhase.locked;
      notifyListeners();
    }
  }

  Future<void> unlock() async {
    if (phase != AppPhase.locked || _unlocking) return;
    _unlocking = true;
    try {
      bool supported = false;
      try {
        supported = await _auth.isDeviceSupported();
      } catch (_) {
        supported = false;
      }
      if (!supported) {
        // Aucun verrou d'appareil disponible : on n'enferme pas l'utilisateur.
        phase = AppPhase.ready;
        notifyListeners();
        return;
      }
      final ok = await _auth.authenticate(
        localizedReason: 'Déverrouillez Vigie',
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: false),
      );
      if (ok) {
        phase = AppPhase.ready;
        notifyListeners();
      }
    } catch (_) {
      // On reste verrouillé ; l'utilisateur peut réessayer.
    } finally {
      _unlocking = false;
    }
  }
}
