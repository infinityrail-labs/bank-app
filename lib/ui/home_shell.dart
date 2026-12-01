// The frame around the signed-in app: the top bar, the menu (side rail or bottom bar) and which page shows.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/theme_controller.dart';
import '../theme/tokens.dart';
import 'add_money_page.dart';
import 'aurora.dart';
import 'command_palette.dart';
import 'common.dart';
import 'dashboard_page.dart';
import 'send_money_page.dart';
import 'settings_page.dart';
import 'widgets.dart';
import 'dashboard/open_account_dialog.dart';

const _entries = [
  NavEntry('home', 'Home', Icons.home_outlined, Icons.home_rounded),
  NavEntry('send', 'Send', Icons.north_east, Icons.north_east),
  NavEntry('add', 'Add money', Icons.add_card_outlined, Icons.add_card),
  NavEntry('settings', 'Settings', Icons.settings_outlined, Icons.settings),
];

const _titles = ['Home', 'Send money', 'Add money', 'Settings'];

/// The signed-in app: an icon rail on wide screens, a floating pill bar on phones, a "jump to anything"
/// palette on Ctrl/Cmd+K, all over the aurora backdrop.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  void _palette() {
    final state = context.read<AppState>();
    final theme = context.read<ThemeController>();
    final brightness = Theme.of(context).brightness;
    showCommandPalette(context, [
      PaletteAction('Send money', Icons.north_east, () => _go(1)),
      PaletteAction('Add money', Icons.add_card_outlined, () => _go(2)),
      PaletteAction(
          'Open an account', Icons.add, () => showOpenAccountDialog(context)),
      PaletteAction('Go to Home', Icons.home_outlined, () => _go(0)),
      PaletteAction('Go to Settings', Icons.settings_outlined, () => _go(3)),
      PaletteAction('Toggle dark mode', Icons.dark_mode_outlined,
          () => theme.toggle(brightness)),
      PaletteAction('Refresh', Icons.refresh, state.refresh),
      PaletteAction('Sign out', Icons.logout, () => confirmSignOut(context)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final wide = MediaQuery.sizeOf(context).width >= Bp.md;
    final theme = context.read<ThemeController>();
    final dark = Theme.of(context).brightness == Brightness.dark;

    final pages = <Widget>[
      DashboardPage(onSend: () => _go(1), onAddMoney: () => _go(2)),
      const SendMoneyPage(),
      const AddMoneyPage(),
      const SettingsPage(),
    ];

    final content = Column(children: [
      if (state.loadError != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x3, Sp.x4, 0),
          child: Notice(state.loadError!,
              tone: Tone.warning, icon: Icons.cloud_off_outlined),
        ),
      Expanded(child: IndexedStack(index: _index, children: pages)),
    ]);

    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          if (wide)
            Padding(
              padding: const EdgeInsets.only(right: Sp.x2),
              child: ActionChip(
                key: const Key('search-pill'),
                avatar: const Icon(Icons.search, size: 18),
                label: const Text('Search   Ctrl K'),
                onPressed: _palette,
              ),
            )
          else
            IconButton(
                key: const Key('search-pill'),
                tooltip: 'Search',
                icon: const Icon(Icons.search),
                onPressed: _palette),
          IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: state.refresh),
          IconButton(
            tooltip: dark ? 'Switch to light' : 'Switch to dark',
            icon: Icon(
                dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: () => theme.toggle(Theme.of(context).brightness),
          ),
          if (!wide)
            Padding(
                padding: const EdgeInsets.only(right: Sp.x3, left: Sp.x1),
                child: AvatarInitial(state.email, radius: 16)),
          if (wide) const SizedBox(width: Sp.x2),
        ],
      ),
      body: wide
          ? Row(children: [
              SideRail(
                entries: _entries,
                index: _index,
                onSelect: _go,
                top: const Padding(
                    padding: EdgeInsets.symmetric(vertical: Sp.x4),
                    child: LogoMark()),
                bottom: Column(mainAxisSize: MainAxisSize.min, children: [
                  AvatarInitial(state.email),
                  const SizedBox(height: Sp.x2),
                  IconButton(
                      tooltip: 'Sign out',
                      icon: const Icon(Icons.logout),
                      onPressed: () => confirmSignOut(context)),
                ]),
              ),
              Expanded(child: content),
            ])
          : content,
      bottomNavigationBar: wide
          ? null
          : FloatingNavBar(entries: _entries, index: _index, onSelect: _go),
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): _palette,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _palette,
      },
      child: Focus(autofocus: true, child: AuroraBackground(child: scaffold)),
    );
  }
}
