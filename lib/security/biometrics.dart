/// Fingerprint or face unlock, behind a small interface so it can be tested without a phone.
///
/// IMPORTANT, in plain words: this only opens the app's lock screen faster. It does NOT replace the MPIN at the bank.
/// Sending money still asks for the MPIN, and the server still checks it. A stolen unlocked phone with a registered
/// fingerprint therefore cannot move money on its own.
library;

import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

abstract class Biometrics {
  /// Does this device have a fingerprint or face sensor, with at least one enrolled?
  Future<bool> available();

  /// Ask the operating system to check the person. True only if they passed.
  Future<bool> authenticate(String reason);
}

/// The real thing, using the phone's own screen. Any error means "no", never a crash and never a pass.
class LocalAuthBiometrics implements Biometrics {
  LocalAuthBiometrics([LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> available() async {
    if (kIsWeb) return false;
    try {
      if (!await _auth.canCheckBiometrics) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      // biometricOnly: do not fall back to the phone's PIN, which a bystander may know.
      return await _auth.authenticate(
          localizedReason: reason,
          biometricOnly: true,
          persistAcrossBackgrounding: false);
    } on Object {
      return false;
    }
  }
}

/// Used on the web, in tests and anywhere biometrics are not wanted.
class NoBiometrics implements Biometrics {
  const NoBiometrics();

  @override
  Future<bool> available() async => false;

  @override
  Future<bool> authenticate(String reason) async => false;
}
