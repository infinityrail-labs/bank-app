/// The Settings card: two-factor, MPIN, sign out everywhere.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../widgets.dart';
import 'mpin_dialogs.dart';
import 'two_factor_dialogs.dart';

/// The Settings card: two-factor, MPIN, sign out everywhere.
class SecurityCard extends StatelessWidget {
  const SecurityCard({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.security;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHeader('Security',
            subtitle: 'Protect your money with a second step'),
        SettingRow(
          icon: Icons.shield_outlined,
          title: 'Two-factor sign-in',
          subtitle: s == null
              ? 'Checking…'
              : (s.twoFactorEnabled
                  ? 'On: a code from your authenticator app is needed to sign in (${s.recoveryCodesLeft} recovery codes left)'
                  : 'Off: sign-in needs only your password'),
          action: s == null
              ? null
              : TextButton(
                  key: const Key('two-factor-toggle'),
                  onPressed: () => s.twoFactorEnabled
                      ? showDisableTwoFactorDialog(context)
                      : showEnableTwoFactorDialog(context),
                  child: Text(s.twoFactorEnabled ? 'Turn off' : 'Turn on'),
                ),
        ),
        const Divider(),
        SettingRow(
          icon: Icons.pin_outlined,
          title: 'MPIN',
          subtitle: s == null
              ? 'Checking…'
              : (s.mpinSet
                  ? 'Set: asked before sending money and when you open the app'
                  : 'Not set: choose 6 digits to protect payments'),
          action: s == null
              ? null
              : TextButton(
                  key: const Key('mpin-set'),
                  onPressed: () => showSetMpinDialog(context),
                  child: Text(s.mpinSet ? 'Change' : 'Set up')),
        ),
        if (state.biometricsAvailable && (s?.mpinSet ?? false)) ...[
          const Divider(),
          SettingRow(
            icon: Icons.fingerprint,
            title: 'Fingerprint or face unlock',
            subtitle: state.biometricUnlockOn
                ? 'On: opens the app. Sending money still asks for your MPIN'
                : 'Off: open the app with your MPIN only',
            action: Switch(
                key: const Key('biometric-toggle'),
                value: state.biometricUnlockOn,
                onChanged: (on) => state.setBiometricUnlock(on)),
          ),
        ],
        const Divider(),
        SettingRow(
          icon: Icons.devices_other_outlined,
          title: 'Sign out everywhere',
          subtitle: 'Ends your session on every device, including this one',
          action: TextButton(
              key: const Key('sign-out-everywhere'),
              onPressed: () => confirmSignOutEverywhere(context),
              child: const Text('Sign out all')),
        ),
      ]),
    );
  }
}

class SettingRow extends StatelessWidget {
  const SettingRow(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      this.action});

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Sp.x2),
        child: Row(children: [
          IconBadge(icon),
          const SizedBox(width: Sp.x3),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title, style: context.text.titleSmall),
                Text(subtitle, style: context.text.bodySmall)
              ])),
          if (action != null) action!,
        ]),
      );
}
