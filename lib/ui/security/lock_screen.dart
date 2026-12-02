/// Covers the app until the MPIN is entered.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api/bank_api.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../aurora.dart';
import '../widgets.dart';
import 'pin_field.dart';

/// Covers the app until the MPIN is entered. Shown after the app returns from the background, and when it is
/// opened with a saved session.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pin = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Offer the fingerprint or face check once, as soon as the lock screen appears. Cancelling just leaves the
    // MPIN box, which always works.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _biometric();
    });
  }

  Future<void> _biometric() async {
    final state = context.read<AppState>();
    if (!state.biometricUnlockOn) return;
    await state.unlockWithBiometrics();
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_pin.text.length != 6) {
      setState(() => _error = 'Enter your 6-digit MPIN');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().unlock(_pin.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
      _pin.clear();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return AuroraScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Sp.x6),
            child: ConstrainedBox(
              key: const Key('lock-screen'),
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: LogoMark(size: 56)),
                    const SizedBox(height: Sp.x6),
                    Text('Welcome back',
                        style: context.text.headlineMedium,
                        textAlign: TextAlign.center),
                    const SizedBox(height: Sp.x1),
                    Text(state.email ?? '',
                        style: context.text.bodyMedium,
                        textAlign: TextAlign.center),
                    const SizedBox(height: Sp.x6),
                    if (_error != null) ...[
                      Notice(_error!),
                      const SizedBox(height: Sp.x4)
                    ],
                    PinField(
                        controller: _pin,
                        label: 'Enter your MPIN',
                        fieldKey: const Key('lock-pin'),
                        onDone: (_) => _unlock()),
                    const SizedBox(height: Sp.x4),
                    FilledButton(
                        onPressed: _busy ? null : _unlock,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Unlock')),
                    if (state.biometricUnlockOn) ...[
                      const SizedBox(height: Sp.x2),
                      OutlinedButton.icon(
                          key: const Key('lock-biometric'),
                          onPressed: _busy ? null : _biometric,
                          icon: const Icon(Icons.fingerprint),
                          label: const Text('Use fingerprint or face')),
                    ],
                    const SizedBox(height: Sp.x2),
                    TextButton(
                        onPressed: () => state.signOut(),
                        child: const Text('Sign out instead')),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
