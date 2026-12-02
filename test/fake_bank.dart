import 'dart:async';
import 'dart:convert';

import 'package:bank_app/api/bank_api.dart';
import 'package:bank_app/state/app_state.dart';
import 'package:bank_app/storage/stores.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A pretend bank server, so the app can be tested without a network.
class FakeBank {
  FakeBank() {
    accounts = [
      {
        'id': '11111111-1111-4111-8111-111111111111',
        'owner': 'Savings',
        'currency': 'INR',
        'minor_unit_digits': 2,
        'balance_minor': 10000000,
        'status': 'active'
      },
      {
        'id': '22222222-2222-4222-8222-222222222222',
        'owner': 'Travel',
        'currency': 'USD',
        'minor_unit_digits': 2,
        'balance_minor': 5000,
        'status': 'active'
      },
    ];
  }

  late List<Map<String, dynamic>> accounts;
  final List<http.Request> requests = [];
  int failNextTransfersWithNetworkError = 0;
  int upiChecksBeforePaid = 2;
  String upiFinalStatus = 'paid';
  int _upiChecks = 0;
  bool loginAllowed = true;

  // Security: two-factor and MPIN
  bool twoFactorOn = false;
  String mfaCode = '123456';
  String? mpin;
  int mpinWrongTries = 0;
  bool loggedOutEverywhere = false;

  // Statement PDF
  bool statementPdfFails = false;
  final List<int> statementPdfBytes = [
    37,
    80,
    68,
    70,
    45,
    49,
    46,
    52
  ]; // "%PDF-1.4"

  // Forgot password
  String resetCode = '654321';
  int resetWrongTries = 0;

  http.Client get client => MockClient((request) async {
        requests.add(request);
        final path = request.url.path;
        Map<String, dynamic> body() =>
            jsonDecode(request.body) as Map<String, dynamic>;
        http.Response json(Object data, [int status = 200]) =>
            http.Response(jsonEncode(data), status,
                headers: {'content-type': 'application/json'});

        if (path == '/auth/login' && loginAllowed && twoFactorOn) {
          return json({'mfa_required': true, 'mfa_token': 'mfa-1'});
        }
        if (path == '/auth/login/2fa') {
          return body()['code'] == mfaCode && body()['mfa_token'] == 'mfa-1'
              ? json({'token': 'tok-123', 'expires_at': 9999999999})
              : json({'error': 'wrong or expired code'}, 401);
        }
        if (path == '/auth/login') {
          return loginAllowed
              ? json({'token': 'tok-123', 'expires_at': 9999999999})
              : json({'error': 'wrong email or password'}, 401);
        }
        if (path == '/auth/register') {
          return json({'id': 'u1', 'email': body()['email']}, 201);
        }
        if (path == '/auth/password-reset/request') {
          return http.Response('', 202);
        }
        if (path == '/auth/password-reset/confirm') {
          if (body()['code'] != resetCode) {
            resetWrongTries++;
            return json({'error': 'wrong or expired code'}, 401);
          }
          return http.Response('', 204);
        }
        if (path.endsWith('/statement.pdf')) {
          if (request.headers['Authorization'] != 'Bearer tok-123') {
            return json({'error': 'login required'}, 401);
          }
          if (statementPdfFails) {
            return json({'error': 'account not found'}, 404);
          }
          return http.Response.bytes(statementPdfBytes, 200,
              headers: {'content-type': 'application/pdf'});
        }
        if (path == '/auth/logout') return http.Response('', 204);
        if (request.headers['Authorization'] != 'Bearer tok-123') {
          return json({'error': 'login required'}, 401);
        }
        if (path == '/auth/security') {
          return json({
            'two_factor_enabled': twoFactorOn,
            'mpin_set': mpin != null,
            'recovery_codes_left': twoFactorOn ? 10 : 0
          });
        }
        if (path == '/auth/2fa/setup') {
          return json({
            'secret': 'JBSWY3DPEHPK3PXP',
            'otpauth_uri':
                'otpauth://totp/InfinityRail:asha%40example.com?secret=JBSWY3DPEHPK3PXP&issuer=InfinityRail'
          });
        }
        if (path == '/auth/2fa/enable') {
          if (body()['code'] != mfaCode) {
            return json({'error': 'wrong or expired code'}, 401);
          }
          twoFactorOn = true;
          return json({
            'recovery_codes': [
              for (var i = 0; i < 10; i++) 'abcde1234$i-fghij5678$i'
            ]
          });
        }
        if (path == '/auth/2fa/disable') {
          if (body()['code'] != mfaCode) {
            return json({'error': 'wrong or expired code'}, 401);
          }
          twoFactorOn = false;
          return http.Response('', 204);
        }
        if (path == '/auth/mpin' && request.method == 'PUT') {
          mpin = body()['mpin'] as String;
          return http.Response('', 204);
        }
        if (path == '/auth/mpin/verify') {
          if (body()['mpin'] == mpin) return http.Response('', 204);
          mpinWrongTries++;
          return json({'error': 'wrong MPIN'}, 403);
        }
        if (path == '/auth/logout-all') {
          loggedOutEverywhere = true;
          return http.Response('', 204);
        }
        if (path == '/me') {
          return json({'id': 'u1', 'email': 'asha@example.com'});
        }
        if (path == '/accounts' && request.method == 'GET') {
          return json(accounts);
        }
        if (path == '/accounts' && request.method == 'POST') {
          final b = body();
          final a = {
            'id': '33333333-3333-4333-8333-333333333333',
            'owner': b['owner'],
            'currency': b['currency'],
            'minor_unit_digits': 2,
            'balance_minor': 0,
            'status': 'active'
          };
          accounts = [...accounts, a];
          return json(a, 201);
        }
        if (path.endsWith('/transactions')) {
          return json({
            'transactions': [
              {
                'id': 't2',
                'kind': 'transfer_out',
                'amount_minor': 2500,
                'balance_after_minor': 9997500,
                'created_at': 1700000100
              },
              {
                'id': 't1',
                'kind': 'deposit',
                'amount_minor': 10000000,
                'balance_after_minor': 10000000,
                'created_at': 1700000000
              },
            ],
            'next_before': null,
          });
        }
        if (path == '/transfers') {
          if (failNextTransfersWithNetworkError > 0) {
            failNextTransfersWithNetworkError--;
            throw http.ClientException('connection reset');
          }
          final b = body();
          if (mpin != null && b['mpin'] != mpin) {
            return json(
                {'error': 'your MPIN is required for this action'}, 403);
          }
          return json({
            'from_currency': 'INR',
            'to_currency': 'INR',
            'debited_minor': b['amount_minor'],
            'credited_minor': b['amount_minor'],
            'from_balance_minor': 0,
            'to_balance_minor': 0
          });
        }
        if (path == '/upi/sessions' && request.method == 'POST') {
          return json(_session('pending'), 201);
        }
        if (path.startsWith('/upi/sessions/')) {
          _upiChecks++;
          return json(_session(
              _upiChecks >= upiChecksBeforePaid ? upiFinalStatus : 'pending'));
        }
        return json({'error': 'not found'}, 404);
      });

  Map<String, dynamic> _session(String status) => {
        'id': 'sess-1',
        'account_id': accounts.first['id'],
        'amount_minor': 50000,
        'currency': 'INR',
        'status': status,
        'upi_uri':
            'upi://pay?pa=shop@okbank&pn=Bank&am=500.00&cu=INR&tr=sess-1',
        'created_at': 1700000000,
        'expires_at': 4000000000,
        'utr': null,
        'paid_late': false,
      };

  List<http.Request> to(String path) =>
      requests.where((r) => r.url.path == path).toList();
}

/// An app state wired to a [FakeBank], already signed in unless [signedIn] is false.
Future<({AppState state, FakeBank bank})> signedInState(
    {bool signedIn = true, TokenStore? tokens}) async {
  final bank = FakeBank();
  final store = tokens ?? MemoryTokenStore();
  if (signedIn) await store.write('tok-123');
  final state = AppState(
      api: BankApi(baseUrl: 'http://bank.test', client: bank.client),
      tokens: store,
      settings: MemorySettingsStore());
  await state.boot();
  return (state: state, bank: bank);
}
