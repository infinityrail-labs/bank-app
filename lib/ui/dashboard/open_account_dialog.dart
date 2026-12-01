/// The dialog that opens an account. Used from Home and from the command palette.
library;

import 'package:flutter/material.dart' hide Flow;
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme/tokens.dart';
import '../common.dart';

/// The dialog that opens an account. Used from Home and from the command palette.
Future<void> showOpenAccountDialog(BuildContext context) async {
  final name = TextEditingController();
  var currency = 'INR';
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Open an account'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: name,
                autofocus: true,
                decoration: const InputDecoration(
                    labelText: 'Name for this account', hintText: 'Savings')),
            const SizedBox(height: Sp.x4),
            DropdownButtonFormField<String>(
              initialValue: currency,
              decoration: const InputDecoration(labelText: 'Currency'),
              items: [
                for (final c in supportedCurrencies)
                  DropdownMenuItem(value: c, child: Text(c))
              ],
              onChanged: (v) => setState(() => currency = v ?? currency),
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Open')),
        ],
      ),
    ),
  );
  if (ok != true || name.text.trim().isEmpty || !context.mounted) return;
  try {
    await context.read<AppState>().openAccount(name.text.trim(), currency);
  } catch (e) {
    if (context.mounted) showApiError(context, e);
  }
}
