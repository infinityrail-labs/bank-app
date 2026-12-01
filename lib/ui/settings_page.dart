// Settings: who you are, light or dark, security options, and which bank server the app talks to.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'security_ui.dart';
import 'widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = context.watch<ThemeController>();
    return ListView(padding: pagePadding(context), children: [
      Constrained(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AppCard(
            child: Row(children: [
              AvatarInitial(state.email, radius: 26),
              const SizedBox(width: Sp.x4),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Signed in as', style: context.text.bodySmall),
                      Text(state.email ?? '',
                          style: context.text.titleMedium,
                          overflow: TextOverflow.ellipsis),
                    ]),
              ),
            ]),
          ),
          const SizedBox(height: Sp.x4),
          AppCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SectionHeader('Appearance',
                  subtitle: 'Choose how the app looks'),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_outlined),
                      label: Text('System')),
                  ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Light')),
                  ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Dark')),
                ],
                selected: {theme.mode},
                onSelectionChanged: (s) => theme.set(s.first),
              ),
            ]),
          ),
          const SizedBox(height: Sp.x4),
          const SecurityCard(),
          const SizedBox(height: Sp.x4),
          AppCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SectionHeader('Bank server'),
              Text(state.baseUrl, style: context.text.bodyMedium),
              const SizedBox(height: Sp.x2),
              Text('Your session is kept in secure storage on this device.',
                  style: context.text.bodySmall),
            ]),
          ),
          const SizedBox(height: Sp.x6),
          OutlinedButton.icon(
            onPressed: () => confirmSignOut(context),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
            style: OutlinedButton.styleFrom(
                foregroundColor: context.semantic.danger,
                side: BorderSide(
                    color: context.semantic.danger.withValues(alpha: 0.5))),
          ),
        ]),
      ),
    ]);
  }
}
