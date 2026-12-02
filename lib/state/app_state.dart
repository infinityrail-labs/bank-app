/// What the whole app knows: who is signed in and their accounts. Screens read this and call its methods;
/// they never talk to the network directly.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/bank_api.dart';
import '../security/biometrics.dart';
import '../storage/statement_saver.dart';
import '../storage/stores.dart';

/// The address of the bank server. Set it at build time with
/// `--dart-define=API_BASE_URL=https://api.yourbank.com`; people can also change it in Settings.
const String _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

String defaultBaseUrl() {
  if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
  // The Android emulator reaches the computer it runs on at 10.0.2.2, not at localhost.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8080';
  }
  return 'http://localhost:8080';
}

class AppState extends ChangeNotifier {
  AppState(
      {required this.api,
      required this.tokens,
      required this.settings,
      this.biometrics = const NoBiometrics(),
      this.statements = const NoStatementSaver()});

  /// Where statement PDFs are saved.
  final StatementSaver statements;

  /// Fingerprint / face unlock for the lock screen (never replaces the MPIN at the bank).
  final Biometrics biometrics;
  bool biometricsAvailable = false;
  bool biometricUnlockOn = false;

  final BankApi api;
  final TokenStore tokens;
  final SettingsStore settings;

  bool booting = true;
  bool busy = false;

  /// True while accounts are being (re)loaded: the accounts screen shows placeholders instead of an empty page.
  bool loadingAccounts = false;
  String? email;
  List<Account> accounts = const [];
  String? loadError;

  /// Recent statement lines per account (newest first), for the Home charts and activity feed.
  Map<String, List<Txn>> history = const {};

  bool get signedIn => api.token != null;

  /// The latest activity across all accounts, newest first.
  List<({Account account, Txn txn})> recent({int limit = 8}) {
    final byId = {for (final a in accounts) a.id: a};
    final all = <({Account account, Txn txn})>[
      for (final e in history.entries)
        if (byId[e.key] != null)
          for (final t in e.value) (account: byId[e.key]!, txn: t),
    ]..sort((a, b) => b.txn.createdAt.compareTo(a.txn.createdAt));
    return all.take(limit).toList();
  }

  /// Load the latest statement lines of every account. A failure here only means the charts stay empty.
  Future<void> loadHistory() async {
    final open = accounts.where((a) => !a.isClosed).toList();
    final loaded = <String, List<Txn>>{};
    await Future.wait(open.map((a) async {
      try {
        loaded[a.id] = (await api.statement(a.id, limit: 30)).transactions;
      } on ApiException {
        // ignore: the charts for this account stay empty
      }
    }));
    history = loaded;
    notifyListeners();
  }

  String get baseUrl => api.baseUrl;

  /// Called once at start: restore the server address and the saved session, if any.
  Future<void> boot() async {
    final saved = await settings.baseUrl();
    if (saved != null && saved.isNotEmpty) api.baseUrl = saved;
    api.token = await tokens.read();
    biometricsAvailable = await biometrics.available();
    biometricUnlockOn = biometricsAvailable && await settings.biometricUnlock();
    if (api.token != null) {
      try {
        email = await api.myEmail();
        accounts = await api.accounts();
        unawaited(loadHistory());
        await loadSecurity();
        locked = security?.mpinSet ??
            false; // a saved session still needs the MPIN to open the app
      } on ApiException catch (e) {
        if (e.isLoggedOut) {
          await _forget();
        } else {
          loadError = e
              .message; // keep the session: the bank may just be unreachable right now
        }
      }
    }
    booting = false;
    notifyListeners();
  }

  Future<void> setBaseUrl(String url) async {
    api.baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    await settings.setBaseUrl(api.baseUrl);
    notifyListeners();
  }

  /// Step one of signing in, in plain words:
  ///   - Send the email and password to the bank.
  ///   - If the bank says "now type your 6-digit code", return a ticket (the challenge token). The sign-in screen
  ///     then asks for the code and calls [completeTwoFactor] with that ticket.
  ///   - Otherwise the bank has given us a session token: keep it safe and load the person's accounts.
  /// Returns null when fully signed in, or the ticket when a code is still needed.
  Future<String?> signIn(String emailAddress, String password) async {
    final step = await api.loginStep(emailAddress, password);
    email = emailAddress.trim().toLowerCase();
    if (step.needsCode) return step.mfaToken;
    await _startSession(step.token!);
    return null;
  }

  Future<void> completeTwoFactor(String mfaToken, String code) async =>
      _startSession(await api.loginTwoFactor(mfaToken, code));

  Future<void> _startSession(String token) async {
    api.token = token;
    await tokens.write(token);
    loadError = null;
    locked = false;
    accounts = await api.accounts();
    notifyListeners();
    unawaited(loadHistory());
    unawaited(loadSecurity());
  }

  /// Two-factor and MPIN status, shown in Settings and used to decide whether sending asks for the MPIN.
  SecurityStatus? security;

  /// True while the app is covered by the MPIN lock screen.
  bool locked = false;

  Future<void> loadSecurity() async {
    try {
      security = await api.securityStatus();
    } on ApiException {
      // ignore: Settings shows "unknown" and sending still works (the bank asks for the MPIN if it needs it)
    }
    notifyListeners();
  }

  /// Cover the app with the lock screen (when an MPIN is set). Called when the app goes to the background.
  void lock() {
    if (signedIn && (security?.mpinSet ?? false) && !locked) {
      locked = true;
      notifyListeners();
    }
  }

  /// Wrong tries count at the bank (5 wrong locks it for 30 minutes). Throws [ApiException] on a wrong MPIN.
  Future<void> unlock(String mpin) async {
    await api.verifyMpin(mpin);
    locked = false;
    notifyListeners();
  }

  /// Download an account's statement as a PDF and save it. Returns where it was saved. Throws [ApiException] if the bank
  /// refuses, or [StateError] with a readable message if this device cannot save files or the person cancelled.
  Future<String> downloadStatement(Account account) async {
    final bytes = await api.statementPdf(account.id);
    final name = 'statement-${account.currency}-${account.id.substring(0, 8)}';
    final saved = await statements.savePdf(name, bytes);
    if (saved == null) {
      throw StateError('The statement could not be saved on this device.');
    }
    return saved;
  }

  /// Open the lock screen with a fingerprint or face instead of typing the MPIN. Returns false if it was not
  /// offered, was cancelled or did not match; the MPIN always still works. Sending money asks for the MPIN anyway.
  Future<bool> unlockWithBiometrics() async {
    if (!locked || !biometricUnlockOn) return false;
    if (!await biometrics.authenticate('Unlock the app')) return false;
    locked = false;
    notifyListeners();
    return true;
  }

  /// Turn fingerprint / face unlock on or off. Turning it on needs a passing check first, so it is never on by
  /// accident, and needs an MPIN (without one there is no lock screen to speed up).
  Future<bool> setBiometricUnlock(bool on) async {
    if (on) {
      if (!biometricsAvailable || !(security?.mpinSet ?? false)) return false;
      if (!await biometrics
          .authenticate('Turn on fingerprint or face unlock')) {
        return false;
      }
    }
    await settings.setBiometricUnlock(on);
    biometricUnlockOn = on;
    notifyListeners();
    return true;
  }

  Future<void> signOutEverywhere() async {
    await api.logoutEverywhere();
    await _forget();
    notifyListeners();
  }

  Future<void> registerAndSignIn(String emailAddress, String password) async {
    await api.register(emailAddress, password);
    await signIn(emailAddress, password);
  }

  Future<void> signOut() async {
    try {
      if (api.token != null) await api.logout();
    } on Object {
      // Signing out must always work locally, even if the bank cannot be reached.
    }
    await _forget();
    notifyListeners();
  }

  Future<void> _forget() async {
    api.token = null;
    email = null;
    accounts = const [];
    history = const {};
    security = null;
    locked = false;
    biometricUnlockOn = false;
    await settings.setBiometricUnlock(false);
    await tokens.clear();
  }

  Future<void> refresh() async {
    loadingAccounts = true;
    notifyListeners();
    try {
      accounts = await api.accounts();
      loadError = null;
    } on ApiException catch (e) {
      if (e.isLoggedOut) {
        await _forget();
      } else {
        loadError = e.message;
      }
    }
    loadingAccounts = false;
    notifyListeners();
    if (signedIn) unawaited(loadHistory());
  }

  Future<Account> openAccount(String name, String currency) async {
    final account = await api.openAccount(name, currency);
    await refresh();
    return account;
  }
}
