/// Setting or changing the MPIN, and signing out everywhere.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../common.dart';
import 'pin_field.dart';

Future<void> showSetMpinDialog(BuildContext context) async {
  final state = context.read<AppState>();
  final password = TextEditingController();
  final pin = TextEditingController();
  final again = TextEditingController();
  String? mismatch;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(
            state.security?.mpinSet ?? false ? 'Change MPIN' : 'Set an MPIN'),
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    '6 digits. Not something obvious like 123456. You will be asked for it before sending money and when you open the app.',
                    style: context.text.bodySmall),
                const SizedBox(height: Sp.x3),
                TextField(
                    key: const Key('mpin-password'),
                    controller: password,
                    obscureText: true,
                    decoration:
                        const InputDecoration(labelText: 'Account password')),
                const SizedBox(height: Sp.x3),
                PinField(
                    controller: pin,
                    label: 'New MPIN',
                    fieldKey: const Key('mpin-new'),
                    autofocus: false),
                const SizedBox(height: Sp.x3),
                TextField(
                    key: const Key('mpin-again'),
                    controller: again,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                        labelText: 'Type it again',
                        counterText: '',
                        errorText: mismatch)),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (pin.text != again.text) {
                setState(() => mismatch = 'The two MPINs do not match');
                return;
              }
              Navigator.pop(context, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    await state.api.setMpin(password.text, pin.text);
    await state.loadSecurity();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('MPIN saved')));
    }
  } catch (e) {
    if (context.mounted) showApiError(context, e);
  }
}

Future<void> confirmSignOutEverywhere(BuildContext context) async {
  final state = context.read<AppState>();
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Sign out everywhere?'),
      content: const Text(
          'Every device, including this one, will need to sign in again.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out all')),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await state.signOutEverywhere();
  } catch (e) {
    if (context.mounted) showApiError(context, e);
  }
}
