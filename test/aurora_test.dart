import 'package:bank_app/api/bank_api.dart';
import 'package:bank_app/theme/app_theme.dart';
import 'package:bank_app/theme/tokens.dart';
import 'package:bank_app/ui/aurora.dart';
import 'package:bank_app/ui/command_palette.dart';
import 'package:bank_app/ui/insights.dart';
import 'package:bank_app/ui/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Txn txn(String kind, int amount, int after, DateTime at) => Txn(
    id: '$at$kind',
    kind: kind,
    amountMinor: amount,
    balanceAfterMinor: after,
    createdAt: at);
Account account(int balance) => Account(
    id: 'abcd1234',
    owner: 'Savings',
    currency: 'INR',
    digits: 2,
    balanceMinor: balance,
    status: 'active');

void main() {
  group('insights', () {
    test('greeting follows the hour', () {
      expect(greeting(DateTime(2026, 1, 1, 6)), 'Good morning');
      expect(greeting(DateTime(2026, 1, 1, 13)), 'Good afternoon');
      expect(greeting(DateTime(2026, 1, 1, 19)), 'Good evening');
      expect(greeting(DateTime(2026, 1, 1, 2)), 'Good night');
    });

    test('firstName takes the first word of the email', () {
      expect(firstName('asha.rao@example.com'), 'Asha');
      expect(firstName('RAVI_k@x.io'), 'Ravi');
      expect(firstName(null), 'there');
      expect(firstName('123@x.io'), 'there');
    });

    test('balanceSeries runs oldest first and ends at today\'s balance', () {
      final now = DateTime(2026, 5, 10, 12);
      final newest = [
        txn('deposit', 100, 300, now),
        txn('deposit', 200, 200, now.subtract(const Duration(days: 1)))
      ];
      expect(balanceSeries(account(300), newest), [200.0, 300.0]);
      expect(balanceSeries(account(500), newest), [200.0, 300.0, 500.0],
          reason: 'a stale statement still ends at the real balance');
      expect(balanceSeries(account(500), const []), [500.0, 500.0],
          reason: 'always at least two points to draw');
    });

    test('weeklyFlow buckets by day, splits in and out, ignores older days',
        () {
      final now = DateTime(2026, 5, 10, 12); // a Sunday
      final flow = weeklyFlow([
        txn('deposit', 10000, 0, now),
        txn('withdrawal', 2500, 0, now),
        txn('transfer_in', 5000, 0, now.subtract(const Duration(days: 2))),
        txn('deposit', 999999, 0, now.subtract(const Duration(days: 30))),
      ], now);
      expect(flow.incoming.length, 7);
      expect(flow.incoming.last, 100.0);
      expect(flow.outgoing.last, 25.0);
      expect(flow.incoming[4], 50.0);
      expect(flow.incomingMinor, 15000);
      expect(flow.outgoingMinor, 2500);
      expect(flow.labels.last, 'S');
    });

    test('relativeTime reads like a person', () {
      final now = DateTime(2026, 5, 10, 12);
      expect(relativeTime(now.subtract(const Duration(seconds: 5)), now),
          'just now');
      expect(relativeTime(now.subtract(const Duration(minutes: 5)), now),
          '5 min ago');
      expect(
          relativeTime(now.subtract(const Duration(hours: 3)), now), '3 h ago');
      expect(relativeTime(DateTime(2026, 5, 9, 23), now), 'Yesterday');
      expect(relativeTime(DateTime(2026, 4, 2, 9), now), '2 Apr');
    });
  });

  group('aurora widgets', () {
    Future<void> pump(WidgetTester tester, Widget child,
        {Brightness b = Brightness.dark}) async {
      await tester.pumpWidget(MaterialApp(
          theme: buildTheme(b),
          home: Scaffold(
              body: Center(child: SizedBox(width: 360, child: child)))));
      await tester.pumpAndSettle();
    }

    testWidgets('CountUpText ends on the exact formatted balance',
        (tester) async {
      await pump(tester,
          const CountUpText(minor: 12345678, digits: 2, currency: 'INR'));
      expect(find.text('1,23,456.78 INR'), findsOneWidget);
    });

    testWidgets(
        'Sparkline and FlowBars draw without errors, even with flat or empty data',
        (tester) async {
      await pump(
          tester,
          const Column(children: [
            Sparkline(values: [5, 5]),
            Sparkline(values: [1, 9, 3, 7]),
            FlowBars(
                incoming: [0, 0, 0, 0, 0, 0, 0],
                outgoing: [0, 0, 0, 0, 0, 0, 0],
                labels: ['M', 'T', 'W', 'T', 'F', 'S', 'S']),
          ]));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the floating bar reports taps by index', (tester) async {
      var picked = -1;
      await pump(
          tester,
          FloatingNavBar(entries: const [
            NavEntry('a', 'A', Icons.home, Icons.home),
            NavEntry('b', 'B', Icons.send, Icons.send)
          ], index: 0, onSelect: (i) => picked = i));
      await tester.tap(find.byKey(const Key('nav-b')));
      expect(picked, 1);
    });

    testWidgets('the command palette filters, and Enter runs the first match',
        (tester) async {
      final ran = <String>[];
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showCommandPalette(context, [
                PaletteAction('Send money', Icons.send, () => ran.add('send')),
                PaletteAction('Sign out', Icons.logout, () => ran.add('out')),
              ]),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('command-palette')), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'sign');
      await tester.pump();
      expect(find.text('Send money'), findsNothing);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();
      expect(find.textContaining('Nothing matches'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'sign');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(ran, ['out']);
      expect(find.byKey(const Key('command-palette')), findsNothing,
          reason: 'closes after running');
    });
  });

  group('aurora colours', () {
    test(
        'white text stays readable over every stop of the signature gradient on card faces',
        () {
      for (final c in accountGradientColors()) {
        expect(contrastRatio(Colors.white, c), greaterThanOrEqualTo(4.5),
            reason: '$c');
      }
    });

    test(
        'body text is readable on the night backdrop and on the light backdrop',
        () {
      expect(contrastRatio(Tw.slate50, Aurora.night), greaterThanOrEqualTo(7));
      expect(contrastRatio(Tw.slate900, Tw.slate50), greaterThanOrEqualTo(7));
    });
  });
}

List<Color> accountGradientColors() => [
      for (final c in ['INR', 'USD', 'EUR', 'GBP']) ...accountGradient(c).colors
    ];
