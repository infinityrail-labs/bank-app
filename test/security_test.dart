import 'dart:convert';

import 'package:bank_app/api/bank_api.dart';
import 'package:bank_app/ui/send_money_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_bank.dart';
import 'widget_test.dart' show pumpApp, pumpPage;

void main() {
  forgotPasswordTests();
  group('two-factor sign-in', () {
    testWidgets(
        'a right password then a right code signs in; nothing is saved before the code',
        (tester) async {
      final s = await signedInState(signedIn: false);
      s.bank.twoFactorOn = true;
      await pumpApp(tester, s.state);

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'), 'asha@example.com');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'),
          'correct horse battery');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your code'), findsOneWidget);
      expect(await s.state.tokens.read(), isNull,
          reason: 'the password alone is not a session');
      expect(s.state.signedIn, isFalse);

      await tester.enterText(find.byKey(const Key('mfa-code')), '000000');
      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pumpAndSettle();
      expect(find.text('Wrong or expired code'), findsOneWidget);
      expect(s.state.signedIn, isFalse);

      await tester.enterText(find.byKey(const Key('mfa-code')), '123456');
      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pumpAndSettle();
      expect(find.text('Total balance'), findsOneWidget);
      expect(await s.state.tokens.read(), 'tok-123');
    });

    testWidgets('Back returns to the password step', (tester) async {
      final s = await signedInState(signedIn: false);
      s.bank.twoFactorOn = true;
      await pumpApp(tester, s.state);
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'), 'asha@example.com');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'),
          'correct horse battery');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    });
  });

  group('sending with an MPIN', () {
    Future<void> fill(WidgetTester tester) async {
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Their account id'),
          '33333333-3333-4333-8333-333333333333');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Amount'), '250.00');
      await tester.tap(find.widgetWithText(FilledButton, 'Send'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Send').last);
      await tester.pumpAndSettle();
    }

    testWidgets('with an MPIN set, the person is asked and the bank gets it',
        (tester) async {
      final s = await signedInState();
      s.bank.mpin = '482915';
      await s.state.loadSecurity();
      await pumpPage(tester, s.state, const SendMoneyPage());
      await fill(tester);
      expect(find.text('Confirm with your MPIN'), findsOneWidget);
      expect(s.bank.to('/transfers'), isEmpty,
          reason: 'nothing is sent until the MPIN is typed');
      await tester.enterText(find.byKey(const Key('mpin-field')), '482915');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      final sent = jsonDecode(s.bank.to('/transfers').single.body)
          as Map<String, dynamic>;
      expect(sent['mpin'], '482915');
      expect(find.text('Sent'), findsOneWidget);
    });

    testWidgets('cancelling the MPIN box sends nothing', (tester) async {
      final s = await signedInState();
      s.bank.mpin = '482915';
      await s.state.loadSecurity();
      await pumpPage(tester, s.state, const SendMoneyPage());
      await fill(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(s.bank.to('/transfers'), isEmpty);
    });

    testWidgets(
        'without an MPIN nothing extra is asked and no mpin field is sent',
        (tester) async {
      final s = await signedInState();
      await pumpPage(tester, s.state, const SendMoneyPage());
      await fill(tester);
      expect(find.text('Confirm with your MPIN'), findsNothing);
      expect(
          (jsonDecode(s.bank.to('/transfers').single.body) as Map)
              .containsKey('mpin'),
          isFalse);
    });

    testWidgets('a wrong MPIN shows the bank\'s message', (tester) async {
      final s = await signedInState();
      s.bank.mpin = '482915';
      await s.state.loadSecurity();
      await pumpPage(tester, s.state, const SendMoneyPage());
      await fill(tester);
      await tester.enterText(find.byKey(const Key('mpin-field')), '000111');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(
          find.text('Your MPIN is required for this action'), findsOneWidget);
    });
  });

  group('the MPIN lock', () {
    testWidgets(
        'opening the app with a saved session and an MPIN shows the lock until it is entered',
        (tester) async {
      final s = await signedInState();
      // signedInState booted before the MPIN existed: set it, then boot again like a fresh launch.
      s.bank.mpin = '482915';
      await s.state.boot();
      expect(s.state.locked, isTrue);
      await pumpApp(tester, s.state);
      expect(find.byKey(const Key('lock-screen')), findsOneWidget);
      expect(find.text('Total balance'), findsNothing,
          reason: 'balances stay hidden behind the lock');

      await tester.enterText(find.byKey(const Key('lock-pin')), '000111');
      await tester.tap(find.widgetWithText(FilledButton, 'Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('Wrong MPIN'), findsOneWidget);
      expect(find.byKey(const Key('lock-screen')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('lock-pin')), '482915');
      await tester.tap(find.widgetWithText(FilledButton, 'Unlock'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lock-screen')), findsNothing);
      expect(find.text('Total balance'), findsOneWidget);
    });

    testWidgets(
        'lock() does nothing when no MPIN is set, and covers the app when one is',
        (tester) async {
      final s = await signedInState();
      s.state.lock();
      expect(s.state.locked, isFalse);
      s.bank.mpin = '482915';
      await s.state.loadSecurity();
      s.state.lock();
      expect(s.state.locked, isTrue);
    });

    testWidgets('"Sign out instead" on the lock screen signs out',
        (tester) async {
      final s = await signedInState();
      s.bank.mpin = '482915';
      await s.state.boot();
      await pumpApp(tester, s.state);
      await tester.tap(find.text('Sign out instead'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      expect(await s.state.tokens.read(), isNull);
    });
  });

  group('Settings > Security', () {
    testWidgets(
        'turning on two-factor shows the key and the recovery codes once',
        (tester) async {
      final s = await signedInState();
      await pumpApp(tester, s.state);
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Off: sign-in needs only your password'),
          findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('two-factor-toggle')));
      await tester.tap(find.byKey(const Key('two-factor-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('totp-secret')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('totp-code')), '123456');
      await tester.tap(find.widgetWithText(FilledButton, 'Turn on'));
      await tester.pumpAndSettle();
      expect(find.text('Save your recovery codes'), findsOneWidget);
      expect(find.byKey(const Key('recovery-codes')), findsOneWidget);
      await tester.tap(find.text('I saved them'));
      await tester.pumpAndSettle();
      expect(s.bank.twoFactorOn, isTrue);
      expect(find.textContaining('On: a code from your authenticator app'),
          findsOneWidget);
    });

    testWidgets(
        'setting an MPIN needs the two entries to match, then it is sent with the password',
        (tester) async {
      final s = await signedInState();
      await pumpApp(tester, s.state);
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('mpin-set')));
      await tester.tap(find.byKey(const Key('mpin-set')));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const Key('mpin-password')), 'correct horse battery');
      await tester.enterText(find.byKey(const Key('mpin-new')), '482915');
      await tester.enterText(find.byKey(const Key('mpin-again')), '482916');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('The two MPINs do not match'), findsOneWidget);
      expect(s.bank.mpin, isNull);

      await tester.enterText(find.byKey(const Key('mpin-again')), '482915');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(s.bank.mpin, '482915');
      expect(s.state.security!.mpinSet, isTrue);
    });

    testWidgets('sign out everywhere asks first, then ends the session',
        (tester) async {
      final s = await signedInState();
      await pumpApp(tester, s.state);
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('sign-out-everywhere')));
      await tester.tap(find.byKey(const Key('sign-out-everywhere')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(s.bank.loggedOutEverywhere, isFalse);
      await tester.tap(find.byKey(const Key('sign-out-everywhere')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out all'));
      await tester.pumpAndSettle();
      expect(s.bank.loggedOutEverywhere, isTrue);
      expect(find.text('Welcome back'), findsOneWidget);
    });
  });

  test('BankApi.loginStep tells a code challenge from a session', () async {
    final bank = FakeBank()..twoFactorOn = true;
    final api = BankApi(baseUrl: 'http://bank.test', client: bank.client);
    final step =
        await api.loginStep('asha@example.com', 'correct horse battery');
    expect(step.needsCode, isTrue);
    expect(step.token, isNull);
    expect(await api.loginTwoFactor(step.mfaToken!, '123456'), 'tok-123');
    bank.twoFactorOn = false;
    expect((await api.loginStep('asha@example.com', 'x')).token, 'tok-123');
  });
}

void forgotPasswordTests() {
  group('forgot password', () {
    testWidgets('ask for a code, type it with a new password, then sign in',
        (tester) async {
      final s = await signedInState(signedIn: false);
      await pumpApp(tester, s.state);

      await tester.tap(find.byKey(const Key('forgot-password')));
      await tester.pumpAndSettle();
      expect(find.text('Reset your password'), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('reset-email')), 'ramu@example.com');
      await tester.tap(find.widgetWithText(FilledButton, 'Send code'));
      await tester.pumpAndSettle();
      expect(find.text('Check your email'), findsOneWidget);
      expect(
          s.bank.requests
              .any((r) => r.url.path == '/auth/password-reset/request'),
          isTrue);

      // A wrong code shows the bank's message and changes nothing.
      await tester.enterText(find.byKey(const Key('reset-code')), '000000');
      await tester.enterText(
          find.byKey(const Key('reset-password')), 'a brand new passphrase');
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pumpAndSettle();
      expect(find.text('Wrong or expired code'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('reset-code')), '654321');
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pumpAndSettle();
      expect(find.text('Password changed'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Back to sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('a short new password is refused before anything is sent',
        (tester) async {
      final s = await signedInState(signedIn: false);
      await pumpApp(tester, s.state);
      await tester.tap(find.byKey(const Key('forgot-password')));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const Key('reset-email')), 'ramu@example.com');
      await tester.tap(find.widgetWithText(FilledButton, 'Send code'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reset-code')), '654321');
      await tester.enterText(find.byKey(const Key('reset-password')), 'short');
      await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
      await tester.pumpAndSettle();
      expect(find.text('Use at least 12 characters'), findsOneWidget);
      expect(
          s.bank.requests
              .any((r) => r.url.path == '/auth/password-reset/confirm'),
          isFalse);
    });
  });
}
