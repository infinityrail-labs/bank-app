/// What the whole app knows: who is signed in and their accounts. Screens read this and call its methods;
/// they never talk to the network directly.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/bank_api.dart';
import '../storage/stores.dart';

/// The address of the bank server. Set it at build time with
/// `--dart-define=API_BASE_URL=https://api.yourbank.com`; people can also change it in Settings.
const String _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

String defaultBaseUrl() {
  if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
  // The Android emulator reaches the computer it runs on at 10.0.2.2, not at localhost.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8080';
  return 'http://localhost:8080';
}

class AppState extends ChangeNotifier {
  AppState({required this.api, required this.tokens, required this.settings});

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
    if (api.token != null) {
      try {
        email = await api.myEmail();
        accounts = await api.accounts();
        unawaited(loadHistory());
      } on ApiException catch (e) {
        if (e.isLoggedOut) {
          await _forget();
        } else {
          loadError = e.message; // keep the session: the bank may just be unreachable right now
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

  Future<void> signIn(String emailAddress, String password) async {
    api.token = await api.login(emailAddress, password);
    await tokens.write(api.token!);
    email = emailAddress.trim().toLowerCase();
    loadError = null;
    accounts = await api.accounts();
    notifyListeners();
    unawaited(loadHistory());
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
