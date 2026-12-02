# Changelog

All notable changes to this repository are written here. The format follows [Keep a Changelog](https://keepachangelog.com), and versions follow [Semantic Versioning](https://semver.org).

## [Unreleased]

### Added
- PDF statement download button on every account (`file_saver`), with 5 tests.
- CI builds for Android, Linux, Windows, macOS and iOS (unsigned) on every push.
- Fingerprint or face unlock for the lock screen (`local_auth`), optional and off by default. It does not replace the MPIN for payments. 8 new tests.
- Android release signing from `android/key.properties` (example file included).
- Linux desktop release builds (needs `flutter_secure_storage` 11, below).
- Forgot-password screen (email, code, new password).
- Release workflow that builds an Android APK.

### Changed
- `flutter_secure_storage` 9 to 11 (the old Linux plugin no longer compiled with current compilers).

## [0.1.0] - 2026-12-02

First public release. Flutter customer app with the Aurora look, two-factor and MPIN.
