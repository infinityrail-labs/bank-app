# AGENTS.md: bank-app

Instructions for any coding agent or contributor (Claude, GPT/Codex, Gemini, Copilot, Cursor, or a person). This file is the single source of truth; `CLAUDE.md`, `GEMINI.md` and `.github/copilot-instructions.md` only point here.

## What this is
The Flutter customer app ("Aurora" look) for bank-platform: sign-in, two-factor, MPIN, accounts, send money, UPI add-money, forgot password. State is `provider`; the network is `http` behind `lib/api/bank_api.dart`.

## Commands (CI runs these; Flutter is pinned to 3.47.9)
```bash
flutter pub get
flutter analyze            # must show no issues
dart format lib test
flutter test               # all tests use the fake server in test/fake_bank.dart, no network
flutter build web --dart-define=API_BASE_URL=http://localhost:8080
```

## Conventions
- Money is shown from integer minor units via `lib/api/money.dart`; never use doubles for money.
- The session token and MPIN lock live in secure storage (`lib/storage`). Never log or print them.
- The app only asks; the server decides. Show the server's error message, do not guess.
- Every new screen: fits at 360 px wide without overflow (see `test/theme_test.dart`), has labels for screen readers, and a widget test against `FakeBank`.
- Android release builds are debug-signed until a real upload key is added. Do not claim they are store-ready.

## Ground rules for every contributor, human or AI agent

- **Be honest about limits.** No real bank is connected. Live mode moves no money. Never write or say a feature works, is "production ready", or is "secure" unless it was run and tested. Say what was not verified.
- **Explain for a layman.** Docs and comments use plain words and the three recurring characters: **Ramu** (a customer), **Somu** (a shopkeeper whose company uses the API, a "tenant") and **Hari** (the bank clerk / staff). Define every new word once.
- **No personal details.** This project is published under the organisation name only. Never put a real person's name, email, username, phone number or machine path in code, docs, commits or screenshots. Commits use the repo's configured author; do not change it, and do not add `Co-Authored-By` trailers.
- **No secrets.** Never commit keys, tokens, `.env` files or real customer data. Use `.env.example`.
- **Small, tested changes.** Add or update a test with every behaviour change. Do not skip or weaken tests to make them pass; fix the cause.
- **Ask before anything irreversible or outward-facing:** deleting or recreating repositories, force-pushing, changing branch protection, publishing, sending messages, spending money.
- **Security problems** go to the process in `SECURITY.md`, never into public issues or pull requests.

