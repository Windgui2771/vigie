import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'state/app_state.dart';
import 'theme.dart';
import 'screens/pairing_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/home_shell.dart';
import 'update_dialog.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VigieApp());
}

class VigieApp extends StatefulWidget {
  const VigieApp({super.key});

  @override
  State<VigieApp> createState() => _VigieAppState();
}

class _VigieAppState extends State<VigieApp> with WidgetsBindingObserver {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _state.init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.paused) {
      _state.lock();
    } else if (lifecycle == AppLifecycleState.resumed) {
      if (_state.phase == AppPhase.locked) _state.unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _state,
      child: MaterialApp(
        title: 'Vigie',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ThemeMode.dark,
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final phase = context.watch<AppState>().phase;
    switch (phase) {
      case AppPhase.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case AppPhase.pairing:
        return const PairingScreen();
      case AppPhase.locked:
        return const LockScreen();
      case AppPhase.ready:
        WidgetsBinding.instance.addPostFrameCallback((_) => checkForUpdateOnce(context));
        return const HomeShell();
    }
  }
}
