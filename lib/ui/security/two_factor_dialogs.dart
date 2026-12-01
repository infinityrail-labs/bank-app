/// Turning two-factor on and off, and the one-time recovery codes.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../api/bank_api.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../common.dart';

Future<void> showEnableTwoFactorDialog(BuildContext context) async {
  final state = context.read<AppState>();
  TwoFactorSetup setup;
  try {
    setup = await state.api.twoFactorSetup();
  } catch (e) {
    if (context.mounted) showApiError(context, e);
    return;
  }
  if (!context.mounted) return;
  final code = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        String? error;
        return AlertDialog(
          title: const Text('Turn on two-factor'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 340,
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '1. Scan this with an authenticator app (Google Authenticator, Authy, 1Password…), or type the key.',
                        style: context.text.bodyMedium),
                    const SizedBox(height: Sp.x3),
                    Center(
                        child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.all(Sp.x2),
                            child: QrImageView(
                                data: setup.otpauthUri, size: 168))),
                    const SizedBox(height: Sp.x2),
                    SelectableText(setup.secret,
                        key: const Key('totp-secret'),
                        style: context.text.bodySmall
                            ?.copyWith(letterSpacing: 1.5)),
                    const SizedBox(height: Sp.x4),
                    Text('2. Type the 6-digit code it shows.',
                        style: context.text.bodyMedium),
                    const SizedBox(height: Sp.x2),
                    TextField(
                        key: const Key('totp-code'),
                        controller: code,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: InputDecoration(
                            labelText: 'Code',
                            counterText: '',
                            errorText: error)),
                  ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Turn on')),
          ],
        );
      },
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    final codes = await state.api.twoFactorEnable(code.text.trim());
    await state.loadSecurity();
    if (context.mounted) await showRecoveryCodes(context, codes);
  } catch (e) {
    if (context.mounted) showApiError(context, e);
  }
}

Future<void> showRecoveryCodes(BuildContext context, List<String> codes) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Save your recovery codes'),
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    'If you lose your phone, each of these signs you in once. They are shown only now. Keep them somewhere safe, not on this phone.',
                    style: context.text.bodyMedium),
                const SizedBox(height: Sp.x3),
                SelectableText(codes.join('\n'),
                    key: const Key('recovery-codes'),
                    style: context.text.bodyMedium
                        ?.copyWith(fontFamily: 'monospace', height: 1.6)),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: codes.join('\n'))),
              child: const Text('Copy')),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('I saved them')),
        ],
      ),
    );

Future<void> showDisableTwoFactorDialog(BuildContext context) async {
  final state = context.read<AppState>();
  final password = TextEditingController();
  final code = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Turn off two-factor?'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
            key: const Key('disable-password'),
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password')),
        const SizedBox(height: Sp.x3),
        TextField(
            key: const Key('disable-code'),
            controller: code,
            decoration:
                const InputDecoration(labelText: 'Code or recovery code')),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Turn off')),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    await state.api.twoFactorDisable(password.text, code.text.trim());
    await state.loadSecurity();
  } catch (e) {
    if (context.mounted) showApiError(context, e);
  }
}
