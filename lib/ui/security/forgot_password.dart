// Forgot password: ask for a code by email, then type the code and a new password.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/bank_api.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../widgets.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, this.email = ''});

  /// Pre-filled from the sign-in screen, if the person already typed it.
  final String email;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  late final TextEditingController _email =
      TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();

  /// Step 1 asks for the email; step 2 asks for the code and the new password.
  bool _codeSent = false;
  bool _done = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(BankApi api) job) async {
    final api = context.read<AppState>().api;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job(api);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Enter a valid email address');
      return;
    }
    await _run((api) async {
      await api.requestPasswordReset(email);
      if (mounted) setState(() => _codeSent = true);
    });
  }

  Future<void> _reset() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = 'Enter the code from your email');
      return;
    }
    if (_password.text.characters.length < 12) {
      setState(() => _error = 'Use at least 12 characters');
      return;
    }
    await _run((api) async {
      await api.confirmPasswordReset(
          _email.text.trim(), _code.text.trim(), _password.text);
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final String title = _done
        ? 'Password changed'
        : _codeSent
            ? 'Check your email'
            : 'Reset your password';
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot password')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Sp.x6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title,
                      style: context.text.headlineMedium,
                      textAlign: TextAlign.center),
                  const SizedBox(height: Sp.x2),
                  Text(
                      _done
                          ? 'You were signed out everywhere. Sign in with your new password.'
                          : _codeSent
                              ? 'If that email has an account, we sent a 6-digit code. It works for 10 minutes.'
                              : 'Type your email and we will send you a 6-digit code.',
                      style: context.text.bodyMedium
                          ?.copyWith(color: context.scheme.onSurfaceVariant),
                      textAlign: TextAlign.center),
                  const SizedBox(height: Sp.x6),
                  if (_error != null) ...[
                    Notice(_error!),
                    const SizedBox(height: Sp.x4)
                  ],
                  if (_done)
                    FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Back to sign in'))
                  else if (!_codeSent) ...[
                    TextField(
                      key: const Key('reset-email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      onSubmitted: (_) => _sendCode(),
                      decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.mail_outline)),
                    ),
                    const SizedBox(height: Sp.x6),
                    FilledButton(
                        onPressed: _busy ? null : _sendCode,
                        child: const Text('Send code')),
                  ] else ...[
                    TextField(
                      key: const Key('reset-code'),
                      controller: _code,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      decoration: const InputDecoration(
                          labelText: 'Code',
                          prefixIcon: Icon(Icons.pin_outlined)),
                    ),
                    const SizedBox(height: Sp.x4),
                    TextField(
                      key: const Key('reset-password'),
                      controller: _password,
                      obscureText: _hide,
                      autofillHints: const [AutofillHints.newPassword],
                      onSubmitted: (_) => _reset(),
                      decoration: InputDecoration(
                        labelText: 'New password',
                        helperText: 'At least 12 characters',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                            tooltip: _hide ? 'Show password' : 'Hide password',
                            icon: Icon(_hide
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _hide = !_hide)),
                      ),
                    ),
                    const SizedBox(height: Sp.x6),
                    FilledButton(
                        onPressed: _busy ? null : _reset,
                        child: const Text('Change password')),
                    TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  _codeSent = false;
                                  _error = null;
                                }),
                        child: const Text('Use a different email')),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
