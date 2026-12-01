import 'dart:convert';

import 'package:bank_app/main.dart';
import 'package:bank_app/theme/app_theme.dart';
import 'package:bank_app/theme/theme_controller.dart';
import 'package:bank_app/ui/add_money_page.dart';
import 'package:bank_app/ui/send_money_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bank_app/state/app_state.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'fake_bank.dart';

/// Pump the whole app (it picks sign-in or the signed-in screens itself).
Future<void> pumpApp(WidgetTester tester, AppState state,
    {Size size = const Size(420, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(BankApp(state: state));
  await tester.pumpAndSettle();
}

Future<void> pumpPage(WidgetTester tester, AppState state, Widget page) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<AppState>.value(value: state),
      ChangeNotifierProvider<ThemeController>(
          create: (_) => ThemeController(state.settings)),
    ],
    child: MaterialApp(
        theme: buildTheme(Brightness.light), home: Scaffold(body: page)),
  ));
  await tester.pumpAndSettle();
}

void main() {
  group('signing in', () {
    testWidgets(
        'a signed-out person sees the sign-in screen, and signing in shows their accounts',
        (tester) async {
      final s = await signedInState(signedIn: false);
      await pumpApp(tester, s.state);
      expect(find.text('Welcome back'), findsOneWidget);

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'), 'asha@example.com');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'),
          'correct horse battery');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Total balance'), findsOneWidget);
      expect(find.text('Savings'), findsOneWidget);
      expect(
          find.byKey(const Key('balance-11111111-1111-4111-8111-111111111111')),
          findsOneWidget);
      expect(find.text('1,00,000.00 INR'), findsWidgets,
          reason: 'on the account card and in the total');
      expect(await s.state.tokens.read(), 'tok-123',
          reason: 'the session is kept for next time');
    });

    testWidgets(
        'a wrong password shows the bank\'s message and stays on the sign-in screen',
        (tester) async {
      final s = await signedInState(signedIn: false);
      s.bank.loginAllowed = false;
      await pumpApp(tester, s.state);
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'), 'asha@example.com');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'), 'wrong password!!');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Wrong email or password'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets(
        'creating an account needs a long password before anything is sent',
        (tester) async {
      final s = await signedInState(signedIn: false);
      await pumpApp(tester, s.state);
      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Email'), 'new@example.com');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Password'), 'short');
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Use at least 12 characters'), findsOneWidget);
      expect(s.bank.to('/auth/register'), isEmpty);

      await tester.enterText(find.widgetWithText(TextFormField, 'Password'),
          'a long enough password');
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Total balance'), findsOneWidget);
    });

    testWidgets('a saved but expired session returns to sign-in at start',
        (tester) async {
      final s = await signedInState();
      final fresh = AppState(
          api: s.state.api..token = null,
          tokens: s.state.tokens,
          settings: s.state.settings);
      await s.state.tokens.write('expired-token');
      await fresh.boot();
      expect(fresh.signedIn, isFalse);
      expect(await s.state.tokens.read(), isNull,
          reason: 'the dead token is forgotten');
    });

    testWidgets('signing out clears the session', (tester) async {
      final s = await signedInState();
      await pumpApp(tester, s.state);
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(find.text('asha@example.com'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      expect(await s.state.tokens.read(), isNull);
    });
  });

  group('layout', () {
    testWidgets(
        'a phone gets a floating pill bar, a wide window gets an icon rail',
        (tester) async {
      final s = await signedInState();
      await pumpApp(tester, s.state, size: const Size(400, 800));
      expect(find.byKey(const Key('floating-nav')), findsOneWidget);
      expect(find.byKey(const Key('side-rail')), findsNothing);
      await pumpApp(tester, s.state, size: const Size(1200, 800));
      expect(find.byKey(const Key('side-rail')), findsOneWidget,
          reason: 'the icon rail');
      expect(find.byKey(const Key('floating-nav')), findsNothing);
    });
  });

  group('accounts', () {
    testWidgets('opening an account asks the bank and shows the new account',
        (tester) async {
      final s = await signedInState();
      await pumpApp(tester, s.state);
      await tester.tap(find.text('Open account'));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextField, 'Name for this account'), 'Rainy day');
      await tester.tap(find.widgetWithText(FilledButton, 'Open'));
      await tester.pumpAndSettle();
      expect(s.bank.to('/accounts').where((r) => r.method == 'POST'),
          hasLength(1));
      expect(s.state.accounts.map((a) => a.owner), contains('Rainy day'));
      await tester.drag(find.byType(PageView), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Rainy day'), findsOneWidget,
          reason: 'swipe to the new card');
    });

    testWidgets(
        'tapping an account shows its statement with credits and debits',
        (tester) async {
      final s = await signedInState();
      await pumpApp(tester, s.state);
      await tester.tap(find.text('Savings'));
      await tester.pumpAndSettle();
      expect(find.text('Money added'), findsOneWidget);
      expect(find.text('+1,00,000.00'), findsOneWidget);
      expect(find.text('Sent'), findsOneWidget);
      expect(find.text('-25.00'), findsOneWidget);
    });
  });

  group('sending money', () {
    Future<void> fillAndSend(WidgetTester tester,
        {String amount = '250.00'}) async {
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Their account id'),
          '33333333-3333-4333-8333-333333333333');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Amount'), amount);
      await tester.tap(find.widgetWithText(FilledButton, 'Send'));
      await tester.pumpAndSettle();
    }

    testWidgets(
        'the person confirms, then the bank gets exactly the amount and a key',
        (tester) async {
      final s = await signedInState();
      await pumpPage(tester, s.state, const SendMoneyPage());
      await fillAndSend(tester);
      expect(find.text('Send money?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Send').last);
      await tester.pumpAndSettle();

      final sent = jsonDecode(s.bank.to('/transfers').single.body)
          as Map<String, dynamic>;
      expect(sent['amount_minor'], 25000);
      expect(sent['from'], '11111111-1111-4111-8111-111111111111');
      expect(sent['to'], '33333333-3333-4333-8333-333333333333');
      expect(sent['idempotency_key'], isNotEmpty);
      expect(find.text('Sent'), findsOneWidget);
    });

    testWidgets('cancelling the confirmation sends nothing', (tester) async {
      final s = await signedInState();
      await pumpPage(tester, s.state, const SendMoneyPage());
      await fillAndSend(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(s.bank.to('/transfers'), isEmpty);
    });

    testWidgets(
        'IMPORTANT: retrying after a dropped connection reuses the same key, so money moves once',
        (tester) async {
      final s = await signedInState();
      s.bank.failNextTransfersWithNetworkError = 1;
      await pumpPage(tester, s.state, const SendMoneyPage());

      await fillAndSend(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Send').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not reach the bank'), findsOneWidget);

      // The person taps Send again without changing anything.
      await tester.tap(find.widgetWithText(FilledButton, 'Send'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Send').last);
      await tester.pumpAndSettle();

      final keys = s.bank
          .to('/transfers')
          .map((r) =>
              (jsonDecode(r.body) as Map<String, dynamic>)['idempotency_key'])
          .toList();
      expect(keys, hasLength(2));
      expect(keys[0], keys[1],
          reason: 'the same payment must carry the same key');
      expect(find.text('Sent'), findsOneWidget);
    });

    testWidgets(
        'changing the amount after a failure makes a NEW payment with a new key',
        (tester) async {
      final s = await signedInState();
      s.bank.failNextTransfersWithNetworkError = 1;
      await pumpPage(tester, s.state, const SendMoneyPage());
      await fillAndSend(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Send').last);
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Amount'), '300.00');
      await tester.tap(find.widgetWithText(FilledButton, 'Send'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Send').last);
      await tester.pumpAndSettle();
      final keys = s.bank
          .to('/transfers')
          .map((r) =>
              (jsonDecode(r.body) as Map<String, dynamic>)['idempotency_key'])
          .toSet();
      expect(keys, hasLength(2));
    });

    testWidgets(
        'amounts the person cannot afford or cannot write are stopped before the bank is asked',
        (tester) async {
      final s = await signedInState();
      await pumpPage(tester, s.state, const SendMoneyPage());
      await fillAndSend(tester, amount: '2,00,000');
      expect(find.text('That is more than your balance'), findsOneWidget);
      await fillAndSend(tester, amount: '12.345');
      expect(find.textContaining('Enter an amount like'), findsOneWidget);
      await fillAndSend(tester, amount: '-5');
      expect(find.textContaining('Enter an amount like'), findsOneWidget);
      expect(s.bank.to('/transfers'), isEmpty);
    });

    testWidgets('an account id that is not an id is refused', (tester) async {
      final s = await signedInState();
      await pumpPage(tester, s.state, const SendMoneyPage());
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Their account id'), 'hello');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Amount'), '10');
      await tester.tap(find.widgetWithText(FilledButton, 'Send'));
      await tester.pumpAndSettle();
      expect(find.textContaining('full account id'), findsOneWidget);
    });
  });

  group('adding money by UPI', () {
    testWidgets(
        'shows a QR for the payment link, then confirms when the bank says paid',
        (tester) async {
      final s = await signedInState();
      await pumpPage(tester, s.state,
          const AddMoneyPage(pollEvery: Duration(milliseconds: 50)));
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Amount'), '500');
      await tester.tap(find.text('Get payment code'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(QrImageView), findsOneWidget);
      expect(
          tester.widget<SelectableText>(find.byKey(const Key('upi-link'))).data,
          startsWith('upi://pay?pa=shop@okbank'));
      expect(find.text('Open UPI app'), findsOneWidget);
      expect(find.text('Pay 500.00 INR'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump();
      expect(find.text('Payment received'), findsOneWidget);
      expect(s.bank.to('/accounts').where((r) => r.method == 'GET').length,
          greaterThan(1),
          reason: 'balances are reloaded after payment');
    });

    testWidgets('an expired code says so and does not claim success',
        (tester) async {
      final s = await signedInState();
      s.bank.upiFinalStatus = 'expired';
      await pumpPage(tester, s.state,
          const AddMoneyPage(pollEvery: Duration(milliseconds: 50)));
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Amount'), '500');
      await tester.tap(find.text('Get payment code'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump();
      expect(find.text('This code has expired'), findsOneWidget);
      expect(find.text('Payment received'), findsNothing);
    });

    testWidgets('over the UPI limit is stopped before asking the bank',
        (tester) async {
      final s = await signedInState();
      await pumpPage(tester, s.state, const AddMoneyPage());
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Amount'), '200000');
      await tester.tap(find.text('Get payment code'));
      await tester.pumpAndSettle();
      expect(find.textContaining('limited to'), findsOneWidget);
      expect(s.bank.to('/upi/sessions'), isEmpty);
    });
  });
}
