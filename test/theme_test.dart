import 'package:bank_app/main.dart';
import 'package:bank_app/state/app_state.dart';
import 'package:bank_app/storage/stores.dart';
import 'package:bank_app/theme/app_theme.dart';
import 'package:bank_app/theme/theme_controller.dart';
import 'package:bank_app/theme/tokens.dart';
import 'package:bank_app/ui/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_bank.dart';

void main() {
  group('contrast (WCAG AA needs 4.5 for normal text)', () {
    test('the contrast helper agrees with the published values', () {
      expect(contrastRatio(Colors.white, Colors.black), closeTo(21.0, 0.01));
      expect(contrastRatio(Colors.white, Colors.white), closeTo(1.0, 0.001));
      expect(contrastRatio(Tw.slate500, Colors.white),
          closeTo(4.76, 0.05)); // Tailwind slate-500 on white
    });

    for (final brightness in Brightness.values) {
      test(
          'main text, buttons and tonal colours are readable in ${brightness.name} mode',
          () {
        final theme = buildTheme(brightness);
        final s = theme.colorScheme;
        final c = theme.extension<SemanticColors>()!;
        final pairs = <String, (Color, Color)>{
          'text on page': (s.onSurface, theme.scaffoldBackgroundColor),
          'text on cards': (s.onSurface, s.surface),
          'secondary text on cards': (s.onSurfaceVariant, s.surface),
          'button label on primary': (s.onPrimary, s.primary),
          'text on primary container': (
            s.onPrimaryContainer,
            s.primaryContainer
          ),
          'error text on its container': (s.onErrorContainer, s.errorContainer),
          'success chip': (c.success, c.successSoft),
          'warning chip': (c.warning, c.warningSoft),
          'danger chip': (c.danger, c.dangerSoft),
          'info chip': (c.info, c.infoSoft),
          'neutral chip': (s.onSurfaceVariant, c.mutedSoft),
          'success amount on card': (c.success, s.surface),
          'danger text on card': (c.danger, s.surface),
          'snackbar text': (s.onInverseSurface, s.inverseSurface),
        };
        pairs.forEach((name, pair) {
          expect(contrastRatio(pair.$1, pair.$2), greaterThanOrEqualTo(4.5),
              reason: '$name in ${brightness.name} mode');
        });
      });
    }

    test('white text stays readable on every account card colour', () {
      for (final currency in ['INR', 'USD', 'EUR', 'GBP', 'JPY']) {
        for (final colour in accountGradient(currency).colors) {
          expect(contrastRatio(Colors.white, colour), greaterThanOrEqualTo(4.5),
              reason: '$currency card colour $colour');
        }
      }
    });
  });

  group('theme choice', () {
    test('it is remembered between launches', () async {
      final store = MemorySettingsStore();
      final first = ThemeController(store);
      await first.load();
      expect(first.mode, ThemeMode.system);
      await first.set(ThemeMode.dark);
      final second = ThemeController(store); // a fresh launch
      await second.load();
      expect(second.mode, ThemeMode.dark);
    });

    test('one tap flips light and dark whatever is showing', () async {
      final c = ThemeController(MemorySettingsStore());
      await c.toggle(Brightness.light);
      expect(c.mode, ThemeMode.dark);
      await c.toggle(Brightness.dark);
      expect(c.mode, ThemeMode.light);
    });

    test('garbage in storage falls back to following the device', () async {
      final store = MemorySettingsStore();
      await store.setThemeMode('purple');
      final c = ThemeController(store);
      await c.load();
      expect(c.mode, ThemeMode.system);
    });

    testWidgets('Settings has an Appearance switch that changes the whole app',
        (tester) async {
      final s = await signedInState();
      final controller = ThemeController(s.state.settings);
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester
          .pumpWidget(BankApp(state: s.state, themeController: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(controller.mode, ThemeMode.dark);
      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark);
      expect(Theme.of(tester.element(find.text('Appearance'))).brightness,
          Brightness.dark);
      expect(await s.state.settings.themeMode(), 'dark',
          reason: 'saved for next time');

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.text('Appearance'))).brightness,
          Brightness.light);
    });

    testWidgets('the app bar button flips the theme too', (tester) async {
      final s = await signedInState();
      final controller = ThemeController(s.state.settings);
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester
          .pumpWidget(BankApp(state: s.state, themeController: controller));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch to dark'));
      await tester.pumpAndSettle();
      expect(controller.mode, ThemeMode.dark);
      expect(find.byTooltip('Switch to light'), findsOneWidget);
    });
  });

  group('components', () {
    Future<void> pump(WidgetTester tester, Widget child, {ThemeData? theme}) =>
        tester.pumpWidget(MaterialApp(
            theme: theme, home: Scaffold(body: Center(child: child))));

    testWidgets(
        'status chips and badges work even under a plain MaterialApp (no custom theme)',
        (tester) async {
      await pump(
          tester,
          const Column(children: [
            StatusChip('Frozen', tone: Tone.danger),
            IconBadge(Icons.check, tone: Tone.success),
            Notice('Careful', tone: Tone.warning)
          ]));
      expect(find.text('Frozen'), findsOneWidget);
      expect(find.text('Careful'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a skeleton pulses without leaving a timer behind',
        (tester) async {
      await pump(tester, const AccountsSkeleton(),
          theme: buildTheme(Brightness.light));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(Skeleton), findsWidgets);
      await tester.pumpWidget(
          const SizedBox()); // leaving the page must stop the animation
      expect(tester.takeException(), isNull);
    });

    testWidgets('the empty state shows its message and button', (tester) async {
      var tapped = false;
      await pump(
          tester,
          EmptyState(
              icon: Icons.inbox,
              title: 'Nothing here',
              message: 'Add something',
              action: FilledButton(
                  onPressed: () => tapped = true, child: const Text('Add'))),
          theme: buildTheme(Brightness.dark));
      expect(find.text('Nothing here'), findsOneWidget);
      await tester.tap(find.text('Add'));
      expect(tapped, isTrue);
    });
  });

  group('screens', () {
    Future<void> pumpApp(WidgetTester tester, AppState state,
        {Size size = const Size(420, 900),
        bool dark = false,
        bool settle = true}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final controller = ThemeController(state.settings);
      if (dark) await controller.set(ThemeMode.dark);
      await tester
          .pumpWidget(BankApp(state: state, themeController: controller));
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump(const Duration(
            milliseconds: 100)); // a pulsing skeleton never "settles"
      }
    }

    testWidgets(
        'while accounts load for the first time, placeholders show instead of an empty page',
        (tester) async {
      final s = await signedInState();
      s.state.accounts = const [];
      s.state.loadingAccounts = true;
      await pumpApp(tester, s.state, settle: false);
      expect(find.byType(AccountsSkeleton), findsOneWidget);
      expect(find.text('You have no accounts yet.'), findsNothing);
    });

    testWidgets('a customer with no accounts is invited to open one',
        (tester) async {
      final s = await signedInState();
      s.bank.accounts = [];
      await s.state.refresh();
      await pumpApp(tester, s.state);
      expect(find.text('You have no accounts yet.'), findsOneWidget);
      expect(find.text('Open your first account'), findsOneWidget);
    });

    for (final size in [
      const Size(360, 740),
      const Size(420, 900),
      const Size(820, 1000),
      const Size(1400, 900)
    ]) {
      for (final dark in [false, true]) {
        testWidgets(
            'every tab fits without overflow at ${size.width.toInt()}px wide (${dark ? 'dark' : 'light'})',
            (tester) async {
          final s = await signedInState();
          await pumpApp(tester, s.state, size: size, dark: dark);
          for (final tab in ['home', 'send', 'add', 'settings']) {
            await tester.tap(find.byKey(Key('nav-$tab')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull,
                reason: '$tab at ${size.width}px');
          }
        });
      }
    }

    testWidgets(
        'the sign-in screen uses the two-column brand layout when wide, one column when narrow',
        (tester) async {
      final s = await signedInState(signedIn: false);
      await pumpApp(tester, s.state, size: const Size(1300, 800));
      expect(find.text('Banking that stays out of your way.'), findsOneWidget);
      await pumpApp(tester, s.state, size: const Size(400, 800));
      expect(find.text('Banking that stays out of your way.'), findsNothing);
      expect(find.text('Welcome back'), findsOneWidget);
    });
  });
}
