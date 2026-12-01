// Remembers whether you chose light, dark, or "follow my phone".

import 'package:flutter/material.dart';

import '../storage/stores.dart';

/// Light, dark, or follow the device. The choice is remembered between launches.
class ThemeController extends ChangeNotifier {
  ThemeController(this._store);

  final SettingsStore _store;
  ThemeMode mode = ThemeMode.system;

  Future<void> load() async {
    mode = switch (await _store.themeMode()) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    notifyListeners();
  }

  Future<void> set(ThemeMode value) async {
    mode = value;
    notifyListeners();
    await _store.setThemeMode(switch (value) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system'
    });
  }

  /// One tap flips between light and dark, whatever the device currently shows.
  Future<void> toggle(Brightness current) =>
      set(current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
}
