# Bank app (Flutter)

A customer banking app that runs from ONE codebase on **Android, iOS, web, Windows, macOS and Linux**.
It talks to the Rust backend (the **bank-platform** repo) over HTTPS and JSON. All money logic lives on the server: the app only
asks, shows, and never decides.

What it does: sign up and sign in, open accounts in any supported currency, see balances and statements
(newest first, paged), send money (to your own accounts or to any account id) with a confirmation step, and add
money to a rupee account by UPI (QR code, "open UPI app" button, copyable link, live confirmation from the bank).

## Run it
1. Start the backend (see the bank-platform README). For adding money by UPI it needs `UPI_VPA` set. **For the web app, the
   backend must also allow the app's address:** `CORS_ALLOWED_ORIGINS=https://app.yourbank.com` (exact addresses,
   comma-separated; unlisted sites get no permission).
2. Tell the app where the backend is:
   ```bash
   flutter run -d chrome  --dart-define=API_BASE_URL=http://localhost:8080
   flutter run -d linux   --dart-define=API_BASE_URL=http://localhost:8080
   flutter run -d <phone> --dart-define=API_BASE_URL=https://api.yourbank.com
   ```
   Without `API_BASE_URL` it defaults to `http://localhost:8080` (and `http://10.0.2.2:8080` on the Android emulator,
   which is how an emulator reaches your computer). People can also change it from the sign-in screen (server icon).
3. Build for release: `flutter build web | apk | appbundle | ios | macos | windows | linux` with the same
   `--dart-define`. **Production must use `https://`.** Plain http works only in debug builds on Android.

## Look and feel ("Aurora")
The app has its own identity, not a stock template. Everything is in `lib/theme/` and `lib/ui/`:
- **Night and glass.** A deep-navy backdrop with soft teal / violet / fuchsia glows (a light, airy version in light mode);
  cards are frosted glass. The signature gradient (teal to violet to fuchsia) is used sparingly: the active tab, the
  balance line, the primary action.
- **Home** (`dashboard_page.dart`): a greeting, a total-balance panel with a count-up number and a balance line, your
  accounts as swipeable bank cards (chip, masked number, a colour per currency), quick actions, a seven-day in/out chart
  and recent activity from every account. Two columns on wide screens.
- **Navigation:** a floating pill bar on phones, an icon rail on tablets, desktop and wide web windows, and a
  **Ctrl+K / Cmd+K command palette** (also the search button) to jump anywhere: send, add money, open an account,
  switch theme, sign out.
- **Light and dark**, following the device or chosen in Settings (or the sun/moon button), and remembered.
- Tailwind-style tokens (`tokens.dart`: palettes, 4-point spacing, radii, shadows, breakpoints) and Material component
  themes (`app_theme.dart`) still underpin it, so forms, dialogs, chips and buttons stay consistent.
- Every text/background pair in both themes, and white text on every account card colour, is tested to meet the WCAG AA
  contrast ratio (4.5:1).
To change the look, edit the tokens (`Aurora` in `tokens.dart`) and `buildTheme`; screens use named widgets (`GlassCard`,
`AccountCardFace`, `AppCard`, `StatusChip`, `Skeleton`, `EmptyState`, `Notice`) and never hard-code colours.

## Security features
- **Two-factor sign-in** with any authenticator app (Settings > Security). Ten one-time recovery codes are shown once.
- **MPIN** (6 digits): asked before sending money and when the app is opened or returns from the background.
  Five wrong tries lock it for 30 minutes (enforced by the server).
- **Sign out everywhere** ends every session.
See `docs/CUSTOMER_SECURITY.md` in bank-platform for the API and the limits.

## Code layout
`lib/api` (server calls), `lib/state` (app state), `lib/theme` (tokens and theme), `lib/ui` (screens), with bigger
screens split into folders: `ui/aurora/` (backdrop, cards, charts, navigation), `ui/dashboard/` (Home pieces),
`ui/security/` (lock screen, MPIN and two-factor dialogs). Run `dart format lib test` before committing.

## Learn the code
The developer handbook (`developer/04-app-walkthrough.md`) and the customer tutorial (`guides/tutorial-customer.md`) are in the **bank-docs** repo.

## Safe by design
- The sign-in token is kept in the platform's secure storage (Keychain, Keystore, encrypted storage), never in
  plain preferences or logs. Signing out works even with no connection.
- **No API keys, no secrets in the app.** Everything it can do is limited to the signed-in customer; the server
  enforces ownership, limits, freezes and KYC.
- Sending money uses an **idempotency key**: if the connection drops and the customer taps Send again, the same key is
  sent, so the bank recognises the retry and the money moves ONCE (tested). Changing any field makes a new payment.
- Amounts are parsed and shown with integer arithmetic (no floating point), with Indian digit grouping for rupees.
- Server faults are shown as a plain message; technical detail never reaches the screen.

## Tests
`flutter test` (93 tests: money formatting and parsing, the API client against a fake server, the screens including the
retry-safety above, the design system (contrast, theme switching and persistence, skeletons, empty states), the Home
insights (greeting, balance line, weekly flow, relative time), the command palette, two-factor sign-in, the MPIN prompt and lock screen, and that every tab fits without
overflow at four widths in both themes) and `flutter analyze` (clean).
It has also been built for web and used against the real backend in a browser, in light and dark and at phone and
desktop widths (Aurora redesign checked on Home, statement and the palette): sign in, accounts, statement, send, UPI QR, signed bank confirmation, balance update.

## Not done / not verified here
- **Builds:** CI builds the app on every push for Android (release APK), Linux, Windows, macOS and iOS (`--no-codesign`); see `.github/workflows/platforms.yml`. That proves it compiles, not that it runs. Locally I also built web, the APK (about 55 MB) and Linux. The APK is signed with the **debug key** until you add your own: copy `android/key.properties.example` to `android/key.properties` (never commit it or your `.jks`). Nothing was run on a real phone or desktop session, and iOS/macOS builds are unsigned (an Apple developer account is needed to sign). Windows builds on Visual Studio 2022 because `local_auth_windows` uses a compiler flag the newest Visual Studio removed.
  settings are in place (internet permission and "may open UPI apps" on Android and iOS, network entitlement on
  macOS) and the Dart code is platform-neutral, but build and try each one before release.
- Opening a UPI app (`upi://` link) needs a real phone with a UPI app installed.
- **PDF statements:** each account page has a PDF button that downloads the bank's statement (`GET /accounts/{id}/statement.pdf`) and saves it with the `file_saver` package (a browser download on the web, the system's save on phones and computers). Tested against a fake bank and a fake saver; the actual saving was not tried on a real device. It is a copy of the ledger, not a certified bank statement.
- **Fingerprint or face unlock** is built (`local_auth`; off by default, in Settings > Security). It only opens the app's lock screen faster: sending money still asks for the MPIN and the server still checks it. It was tested with a fake sensor and compiles for Android (`USE_BIOMETRIC`, a `FlutterFragmentActivity`) and iOS (`NSFaceIDUsageDescription`), but has **not** been tried on a real phone. No push notifications or certificate pinning yet. Forgot-password works through an emailed code (the server needs `NOTIFY_URL` to send real email); SMS codes are not built.
- Sending to someone else needs their full account id; a real product would add payee names or phone/UPI aliases.
- Customer-facing sign-up here is the direct-to-customer path. A client company's own app should call ITS server,
  which calls the platform API with its key (see `docs/INTEGRATION.md` in bank-platform); never put an API key in an app.

## License
MIT. See [LICENSE](LICENSE).

## Contributing and security
See [CONTRIBUTING.md](CONTRIBUTING.md) to help, and [SECURITY.md](SECURITY.md) to report a vulnerability privately. License: [MIT](LICENSE).
