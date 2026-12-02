import 'package:bank_app/security/biometrics.dart';
import 'package:bank_app/state/app_state.dart';
import 'package:bank_app/api/bank_api.dart';
import 'package:bank_app/storage/stores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_bank.dart';
import 'widget_test.dart' show pumpApp;

/// A pretend fingerprint sensor.
class FakeBiometrics implements Biometrics {
  FakeBiometrics({this.isAvailable = true, this.passes = true});
  bool isAvailable;
  bool passes;
  int asked = 0;

  @override
  Future<bool> available() async => isAvailable;

  @override
  Future<bool> authenticate(String reason) async {
    asked++;
    return passes;
  }
}

Future<({AppState state, FakeBank bank, FakeBiometrics sensor})> withSensor(
    {bool mpinSet = true,
    bool available = true,
    bool passes = true,
    bool signedIn = true}) async {
  final bank = FakeBank();
  if (mpinSet) bank.mpin = '482915';
  final store = MemoryTokenStore();
  if (signedIn) await store.write('tok-123');
  final sensor = FakeBiometrics(isAvailable: available, passes: passes);
  final state = AppState(
      api: BankApi(baseUrl: 'http://bank.test', client: bank.client),
      tokens: store,
      settings: MemorySettingsStore(),
      biometrics: sensor);
  await state.boot();
  return (state: state, bank: bank, sensor: sensor);
}

void main() {
  group('fingerprint or face unlock', () {
    test('turning it on needs a passing check and an MPIN', () async {
      final s = await withSensor(passes: false);
      expect(await s.state.setBiometricUnlock(true), isFalse);
      expect(s.state.biometricUnlockOn, isFalse,
          reason: 'a failed check leaves it off');

      final noMpin = await withSensor(mpinSet: false);
      expect(await noMpin.state.setBiometricUnlock(true), isFalse);
      expect(noMpin.sensor.asked, 0,
          reason: 'no MPIN means no lock screen: do not even ask');

      final ok = await withSensor();
      expect(await ok.state.setBiometricUnlock(true), isTrue);
      expect(ok.state.biometricUnlockOn, isTrue);
      expect(await ok.state.settings.biometricUnlock(), isTrue);
    });

    test('it cannot be turned on at all on a device without a sensor',
        () async {
      final s = await withSensor(available: false);
      expect(s.state.biometricsAvailable, isFalse);
      expect(await s.state.setBiometricUnlock(true), isFalse);
    });

    test('a match opens the lock; a mismatch leaves it locked', () async {
      final s = await withSensor();
      await s.state.setBiometricUnlock(true);
      s.state.lock();
      expect(s.state.locked, isTrue);

      s.sensor.passes = false;
      expect(await s.state.unlockWithBiometrics(), isFalse);
      expect(s.state.locked, isTrue);

      s.sensor.passes = true;
      expect(await s.state.unlockWithBiometrics(), isTrue);
      expect(s.state.locked, isFalse);
    });

    test('it never opens anything when the person has not turned it on',
        () async {
      final s = await withSensor();
      s.state.lock();
      expect(await s.state.unlockWithBiometrics(), isFalse);
      expect(s.sensor.asked, 0);
      expect(s.state.locked, isTrue);
    });

    test('it does NOT stand in for the MPIN when sending money', () async {
      final s = await withSensor();
      await s.state.setBiometricUnlock(true);
      s.state.lock();
      await s.state.unlockWithBiometrics();
      // The app is open, but the bank still demands the MPIN for a transfer.
      expect(s.bank.requests.where((r) => r.url.path == '/auth/mpin/verify'),
          isEmpty,
          reason: 'unlocking by fingerprint sent nothing to the bank');
      expect(s.state.security?.mpinSet, isTrue);
    });

    test('signing out turns it off, so the next person starts clean', () async {
      final s = await withSensor();
      await s.state.setBiometricUnlock(true);
      await s.state.signOut();
      expect(s.state.biometricUnlockOn, isFalse);
      expect(await s.state.settings.biometricUnlock(), isFalse);
    });

    testWidgets('the lock screen asks once on its own and also has a button',
        (tester) async {
      final s = await withSensor();
      await s.state.setBiometricUnlock(true);
      s.sensor.passes = false; // the sensor no longer matches
      s.state.lock();
      await pumpApp(tester, s.state);
      expect(find.byKey(const Key('lock-screen')), findsOneWidget);
      expect(s.sensor.asked, greaterThanOrEqualTo(2),
          reason: 'once to turn it on, once automatically on the lock screen');
      final before = s.sensor.asked;

      await tester.tap(find.byKey(const Key('lock-biometric')));
      await tester.pumpAndSettle();
      expect(s.sensor.asked, before + 1);
      expect(find.byKey(const Key('lock-screen')), findsOneWidget,
          reason: 'a failed match keeps the lock');

      s.sensor.passes = true;
      await tester.tap(find.byKey(const Key('lock-biometric')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lock-screen')), findsNothing);
      expect(find.text('Total balance'), findsOneWidget);
    });

    testWidgets('the lock screen shows no fingerprint button when it is off',
        (tester) async {
      final s = await withSensor();
      s.state.lock();
      await pumpApp(tester, s.state);
      expect(find.byKey(const Key('lock-screen')), findsOneWidget);
      expect(find.byKey(const Key('lock-biometric')), findsNothing);
    });
  });
}
