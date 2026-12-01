// Small helpers every screen shares: error pop-ups, page spacing, the sign-out question.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/bank_api.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';

/// Show an error from the bank in a way that fits the situation.
void showApiError(BuildContext context, Object error) {
  final message = error is ApiException
      ? error.message
      : 'Something went wrong. Please try again.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// A page body that stays readable on a wide desktop or web window.
class Constrained extends StatelessWidget {
  const Constrained({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}

/// Padding around scrolling page content, with the same gutters as Tailwind's `p-4 md:p-6`.
///
/// On phones there is extra room at the bottom so the last item can scroll above the floating navigation bar.
EdgeInsets pagePadding(BuildContext context) {
  final wide = MediaQuery.sizeOf(context).width >= Bp.md;
  return wide
      ? const EdgeInsets.all(Sp.x6)
      : const EdgeInsets.fromLTRB(Sp.x4, Sp.x4, Sp.x4, 112);
}

const supportedCurrencies = [
  'INR',
  'USD',
  'EUR',
  'GBP',
  'AED',
  'SGD',
  'AUD',
  'CAD',
  'JPY'
];

/// Ask, then sign out. Used from the side bar and from Settings.
Future<void> confirmSignOut(BuildContext context) async {
  final state = context.read<AppState>();
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Sign out?'),
      content:
          const Text('You will need to sign in again to see your accounts.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out')),
      ],
    ),
  );
  if (ok == true) await state.signOut();
}
