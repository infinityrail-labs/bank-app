// The sign-in and sign-up screen, with the extra step for the one-time code.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/bank_api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../theme/tokens.dart';
import 'security/forgot_password.dart';
import 'widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _registering = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;

  /// Set after the password was right but a one-time code is still needed.
  String? _mfaToken;
  final _code = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final state = context.read<AppState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_registering) {
        await state.registerAndSignIn(_email.text, _password.text);
      } else {
        final challenge = await state.signIn(_email.text, _password.text);
        if (challenge != null && mounted) {
          setState(() {
            _mfaToken = challenge;
            _code.clear();
          });
        }
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyCode() async {
    final code = _code.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Enter the code from your authenticator app');
      return;
    }
    final state = context.read<AppState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await state.completeTwoFactor(_mfaToken!, code);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        // Too many wrong codes ends the challenge: start again from the password.
        if (e.status == 429) _mfaToken = null;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _codeCard(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const LogoMark(size: 44),
        const SizedBox(width: Sp.x3),
        Text('Bank', style: context.text.headlineSmall),
      ]),
      const SizedBox(height: Sp.x8),
      Text('Enter your code',
          style: context.text.headlineMedium, textAlign: TextAlign.center),
      const SizedBox(height: Sp.x1),
      Text(
          'Open your authenticator app and type the 6-digit code. Lost your phone? Use a recovery code.',
          style: context.text.bodyMedium
              ?.copyWith(color: context.scheme.onSurfaceVariant),
          textAlign: TextAlign.center),
      const SizedBox(height: Sp.x6),
      if (_error != null) ...[Notice(_error!), const SizedBox(height: Sp.x4)],
      TextField(
        key: const Key('mfa-code'),
        controller: _code,
        autofocus: true,
        keyboardType: TextInputType.visiblePassword,
        autofillHints: const [AutofillHints.oneTimeCode],
        onSubmitted: (_) => _verifyCode(),
        decoration: const InputDecoration(
            labelText: 'Code', prefixIcon: Icon(Icons.shield_outlined)),
      ),
      const SizedBox(height: Sp.x6),
      FilledButton(
        onPressed: _busy ? null : _verifyCode,
        child: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('Verify'),
      ),
      const SizedBox(height: Sp.x2),
      TextButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                    _mfaToken = null;
                    _error = null;
                  }),
          child: const Text('Back')),
    ]);
  }

  Future<void> _server() async {
    final state = context.read<AppState>();
    final controller = TextEditingController(text: state.baseUrl);
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bank server'),
        content: TextField(
            controller: controller,
            decoration: const InputDecoration(
                labelText: 'Address', hintText: 'https://api.yourbank.com')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Save')),
        ],
      ),
    );
    if (url != null && url.trim().isNotEmpty) await state.setBaseUrl(url);
  }

  Widget _formCard(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const LogoMark(size: 44),
        const SizedBox(width: Sp.x3),
        Text('Bank', style: context.text.headlineSmall),
      ]),
      const SizedBox(height: Sp.x8),
      Text(_registering ? 'Create your account' : 'Welcome back',
          style: context.text.headlineMedium, textAlign: TextAlign.center),
      const SizedBox(height: Sp.x1),
      Text(
          _registering
              ? 'It takes less than a minute.'
              : 'Sign in to see your accounts.',
          style: context.text.bodyMedium
              ?.copyWith(color: context.scheme.onSurfaceVariant),
          textAlign: TextAlign.center),
      const SizedBox(height: Sp.x6),
      if (_error != null) ...[Notice(_error!), const SizedBox(height: Sp.x4)],
      Form(
        key: _form,
        child: Column(children: [
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
                labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
            validator: (v) => (v ?? '').contains('@') && (v ?? '').contains('.')
                ? null
                : 'Enter a valid email address',
          ),
          const SizedBox(height: Sp.x4),
          TextFormField(
            controller: _password,
            obscureText: _hide,
            autofillHints: [
              _registering ? AutofillHints.newPassword : AutofillHints.password
            ],
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: _registering ? 'At least 12 characters' : null,
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                  tooltip: _hide ? 'Show password' : 'Hide password',
                  icon: Icon(_hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hide = !_hide)),
            ),
            validator: (v) {
              final length = (v ?? '').characters.length;
              if (length == 0) return 'Enter your password';
              if (_registering && length < 12) {
                return 'Use at least 12 characters';
              }
              return null;
            },
          ),
        ]),
      ),
      if (!_registering)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const Key('forgot-password'),
            onPressed: _busy
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => ForgotPasswordPage(email: _email.text))),
            child: const Text('Forgot password?'),
          ),
        ),
      const SizedBox(height: Sp.x4),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Text(_registering ? 'Create account' : 'Sign in'),
      ),
      const SizedBox(height: Sp.x2),
      TextButton(
        onPressed: _busy
            ? null
            : () => setState(() {
                  _registering = !_registering;
                  _error = null;
                }),
        child: Text(_registering
            ? 'I already have an account'
            : 'New here? Create an account'),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= Bp.lg;
    final theme = context.read<ThemeController>();
    final actions = [
      IconButton(
          tooltip: 'Light or dark',
          icon: Icon(context.scheme.brightness == Brightness.dark
              ? Icons.light_mode_outlined
              : Icons.dark_mode_outlined),
          onPressed: () => theme.toggle(Theme.of(context).brightness)),
      IconButton(
          tooltip: 'Server settings',
          icon: const Icon(Icons.dns_outlined),
          onPressed: _server),
    ];
    final form = SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Sp.x6),
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child:
                  _mfaToken != null ? _codeCard(context) : _formCard(context)),
        ),
      ),
    );

    return Scaffold(
      body: wide
          ? Row(children: [
              const Expanded(child: _BrandPanel()),
              Expanded(
                  child: Stack(children: [
                form,
                Positioned(
                    top: Sp.x3, right: Sp.x3, child: Row(children: actions))
              ])),
            ])
          : Stack(children: [
              form,
              Positioned(
                  top: Sp.x2,
                  right: Sp.x2,
                  child: SafeArea(child: Row(children: actions)))
            ]),
    );
  }
}

/// The left half of the sign-in screen on wide windows.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    Widget point(IconData icon, String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: Sp.x5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                padding: const EdgeInsets.all(Sp.x2 + 2),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(Rad.lg)),
                child: Icon(icon, color: Colors.white, size: 22)),
            const SizedBox(width: Sp.x4),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: context.text.titleMedium
                            ?.copyWith(color: Colors.white)),
                    Text(body,
                        style: context.text.bodyMedium
                            ?.copyWith(color: Colors.white)),
                  ]),
            ),
          ]),
        );

    return Container(
      decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Aurora.violet, Aurora.nightRaised, Aurora.night])),
      padding: const EdgeInsets.all(Sp.x12),
      child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Banking that stays out of your way.',
                style: context.text.displaySmall?.copyWith(
                    color: Colors.white, fontSize: 36, height: 1.15)),
            const SizedBox(height: Sp.x4),
            Text('Accounts, transfers and UPI in one place.',
                style: context.text.titleMedium?.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w400)),
            const SizedBox(height: Sp.x10),
            point(Icons.bolt_outlined, 'Instant transfers',
                'Move money between accounts in seconds.'),
            point(Icons.qr_code_2, 'Add money with UPI',
                'Scan a code or open your UPI app.'),
            point(Icons.verified_user_outlined, 'Safe by design',
                'Retrying a payment never sends it twice.'),
          ]),
    );
  }
}
