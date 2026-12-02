import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api/bank_api.dart';
import 'security/biometrics.dart';
import 'state/app_state.dart';
import 'storage/statement_saver.dart';
import 'storage/stores.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'ui/home_shell.dart';
import 'ui/login_screen.dart';
import 'ui/security_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = PrefsSettingsStore();
  final state = AppState(
      api: BankApi(baseUrl: defaultBaseUrl()),
      tokens: SecureTokenStore(),
      settings: settings,
      biometrics: LocalAuthBiometrics(),
      statements: const FileSaverStatementSaver())
    ..boot();
  runApp(BankApp(
      state: state, themeController: ThemeController(settings)..load()));
}

class BankApp extends StatelessWidget {
  BankApp({super.key, required this.state, ThemeController? themeController})
      : themeController = themeController ?? ThemeController(state.settings);

  final AppState state;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
        ChangeNotifierProvider<ThemeController>.value(value: themeController),
      ],
      child: Consumer<ThemeController>(
        builder: (context, theme, _) => MaterialApp(
          title: 'Bank',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: theme.mode,
          home: const _Root(),
        ),
      ),
    );
  }
}

/// Chooses what to show: a loading screen, sign-in, or the app.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Leaving the app covers it with the MPIN lock (when an MPIN is set).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      context.read<AppState>().lock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (state.booting) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!state.signedIn) return const LoginScreen();
    return state.locked ? const LockScreen() : const HomeShell();
  }
}
