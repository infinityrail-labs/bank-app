/// Talks to the bank backend over HTTPS. Every screen goes through this one class, so there is one
/// place that knows the addresses, the headers, and how errors are turned into messages.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'money.dart';

/// The server (or the network) said no. [message] is safe to show to the customer.
class ApiException implements Exception {
  ApiException(this.status, this.message);

  /// HTTP status, or 0 when the server could not be reached at all.
  final int status;
  final String message;

  bool get isLoggedOut => status == 401;

  @override
  String toString() => message;
}

class Account {
  Account({
    required this.id,
    required this.owner,
    required this.currency,
    required this.digits,
    required this.balanceMinor,
    required this.status,
    this.frozenReason,
  });

  factory Account.fromJson(Map<String, dynamic> j) => Account(
        id: j['id'] as String,
        owner: j['owner'] as String,
        currency: j['currency'] as String,
        digits: (j['minor_unit_digits'] as num).toInt(),
        balanceMinor: (j['balance_minor'] as num).toInt(),
        status: (j['status'] as String?) ?? 'active',
        frozenReason: j['frozen_reason'] as String?,
      );

  final String id;
  final String owner;
  final String currency;
  final int digits;
  final int balanceMinor;
  final String status;
  final String? frozenReason;

  bool get isFrozen => status == 'frozen';
  bool get isClosed => status == 'closed';
  String get balanceText =>
      formatMinor(balanceMinor, digits, currency: currency);
}

class Txn {
  Txn(
      {required this.id,
      required this.kind,
      required this.amountMinor,
      required this.balanceAfterMinor,
      required this.createdAt});

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        id: j['id'] as String,
        kind: j['kind'] as String,
        amountMinor: (j['amount_minor'] as num).toInt(),
        balanceAfterMinor: (j['balance_after_minor'] as num).toInt(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (j['created_at'] as num).toInt() * 1000),
      );

  final String id;
  final String kind;
  final int amountMinor;
  final int balanceAfterMinor;
  final DateTime createdAt;

  static const _credits = {
    'deposit',
    'transfer_in',
    'collection',
    'payout_reversal',
    'refund_reversal',
    'fee_reversal',
    'chargeback_reversal',
    'fee_income',
  };

  /// Money that came in (shown green, with a plus).
  bool get isCredit => _credits.contains(kind);

  String get label => switch (kind) {
        'deposit' => 'Money added',
        'withdrawal' => 'Withdrawal',
        'transfer_in' => 'Received',
        'transfer_out' => 'Sent',
        'payout' => 'Payout',
        'payout_reversal' => 'Payout returned',
        'collection' => 'Payment received',
        'fee' => 'Fee',
        'fee_reversal' => 'Fee returned',
        'refund' => 'Refund',
        'chargeback' => 'Held for a dispute',
        'chargeback_reversal' => 'Dispute released',
        'recovery' => 'Recovered by the bank',
        _ => kind.replaceAll('_', ' '),
      };
}

class StatementPage {
  StatementPage(this.transactions, this.nextBefore);

  final List<Txn> transactions;

  /// Pass to the next call as `before` to read older entries. Null on the last page.
  final int? nextBefore;
}

/// What the password step of signing in led to: a session token, or a request for a one-time code.
class LoginStep {
  const LoginStep({this.token, this.mfaToken});

  final String? token;
  final String? mfaToken;
  bool get needsCode => mfaToken != null;
}

class SecurityStatus {
  const SecurityStatus(
      {required this.twoFactorEnabled,
      required this.mpinSet,
      required this.recoveryCodesLeft});

  factory SecurityStatus.fromJson(Map<String, dynamic> j) => SecurityStatus(
        twoFactorEnabled: j['two_factor_enabled'] as bool,
        mpinSet: j['mpin_set'] as bool,
        recoveryCodesLeft: (j['recovery_codes_left'] as num).toInt(),
      );

  final bool twoFactorEnabled;
  final bool mpinSet;
  final int recoveryCodesLeft;
}

class TwoFactorSetup {
  const TwoFactorSetup(this.secret, this.otpauthUri);

  final String secret;
  final String otpauthUri;
}

class UpiSession {
  UpiSession(
      {required this.id,
      required this.amountMinor,
      required this.upiUri,
      required this.status,
      required this.expiresAt,
      required this.paidLate});

  factory UpiSession.fromJson(Map<String, dynamic> j) => UpiSession(
        id: j['id'] as String,
        amountMinor: (j['amount_minor'] as num).toInt(),
        upiUri: j['upi_uri'] as String,
        status: j['status'] as String,
        expiresAt: DateTime.fromMillisecondsSinceEpoch(
            (j['expires_at'] as num).toInt() * 1000),
        paidLate: (j['paid_late'] as bool?) ?? false,
      );

  final String id;
  final int amountMinor;
  final String upiUri;

  /// pending, paid or expired
  final String status;
  final DateTime expiresAt;
  final bool paidLate;
}

class TransferResult {
  TransferResult(
      {required this.debitedMinor,
      required this.creditedMinor,
      required this.fromCurrency,
      required this.toCurrency});

  factory TransferResult.fromJson(Map<String, dynamic> j) => TransferResult(
        debitedMinor: (j['debited_minor'] as num).toInt(),
        creditedMinor: (j['credited_minor'] as num).toInt(),
        fromCurrency: j['from_currency'] as String,
        toCurrency: j['to_currency'] as String,
      );

  final int debitedMinor;
  final int creditedMinor;
  final String fromCurrency;
  final String toCurrency;
}

class BankApi {
  BankApi(
      {required this.baseUrl,
      http.Client? client,
      this.token,
      this.timeout = const Duration(seconds: 20)})
      : _http = client ?? http.Client();

  String baseUrl;
  String? token;
  final Duration timeout;
  final http.Client _http;
  final Random _random = Random.secure();

  String newKey() => newIdempotencyKey(_random.nextInt);

  Uri _uri(String path) =>
      Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path');

  Future<dynamic> _call(String method, String path,
      {Object? body, Map<String, String>? headers}) async {
    final request = http.Request(method, _uri(path));
    request.headers['Content-Type'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (headers != null) request.headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    http.Response response;
    try {
      response = await http.Response.fromStream(
          await _http.send(request).timeout(timeout));
    } on TimeoutException {
      throw ApiException(0,
          'The bank did not answer in time. Check your connection and try again.');
    } on Object {
      throw ApiException(
          0, 'Could not reach the bank. Check your connection and try again.');
    }

    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      data = null;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return data;
    final serverMessage = data is Map ? data['error'] as String? : null;
    throw ApiException(
        response.statusCode, _friendly(response.statusCode, serverMessage));
  }

  /// The server's explanations are already written for people. We only fill gaps.
  static String _friendly(int status, String? serverMessage) {
    if (serverMessage != null && serverMessage.isNotEmpty && status < 500) {
      return _capitalize(serverMessage);
    }
    return switch (status) {
      401 => 'Please sign in again.',
      429 => 'Too many attempts. Please wait a moment.',
      >= 500 =>
        'The bank is having trouble. Nothing was changed. Please try again soon.',
      _ => 'Something went wrong (code $status).',
    };
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  // ---- sign in ----

  Future<void> register(String email, String password) =>
      _call('POST', '/auth/register',
          body: {'email': email, 'password': password});

  /// Returns the session token. The app keeps it in secure storage.
  Future<String> login(String email, String password) async {
    final data = await _call('POST', '/auth/login',
        body: {'email': email, 'password': password}) as Map<String, dynamic>;
    return data['token'] as String;
  }

  /// The password step. With two-factor on, the result carries a challenge ([LoginStep.mfaToken]) instead of a token.
  Future<LoginStep> loginStep(String email, String password) async {
    final data = await _call('POST', '/auth/login',
        body: {'email': email, 'password': password}) as Map<String, dynamic>;
    return data['mfa_required'] == true
        ? LoginStep(mfaToken: data['mfa_token'] as String)
        : LoginStep(token: data['token'] as String);
  }

  /// The code step: a 6-digit authenticator code or a recovery code. Returns the session token.
  Future<String> loginTwoFactor(String mfaToken, String code) async {
    final data = await _call('POST', '/auth/login/2fa',
        body: {'mfa_token': mfaToken, 'code': code}) as Map<String, dynamic>;
    return data['token'] as String;
  }

  /// Forgot password, step 1: ask for a code by email. The bank answers the same whether or not the email is known.
  Future<void> requestPasswordReset(String email) =>
      _call('POST', '/auth/password-reset/request', body: {'email': email});

  /// Forgot password, step 2: the emailed code plus the new password. Every old session ends.
  Future<void> confirmPasswordReset(
          String email, String code, String newPassword) =>
      _call('POST', '/auth/password-reset/confirm',
          body: {'email': email, 'code': code, 'new_password': newPassword});

  Future<void> logout() =>
      _call('POST', '/auth/logout', body: <String, dynamic>{});

  Future<void> logoutEverywhere() =>
      _call('POST', '/auth/logout-all', body: <String, dynamic>{});

  // ---- security ----

  Future<SecurityStatus> securityStatus() async => SecurityStatus.fromJson(
      await _call('GET', '/auth/security') as Map<String, dynamic>);

  Future<TwoFactorSetup> twoFactorSetup() async {
    final data =
        await _call('POST', '/auth/2fa/setup', body: <String, dynamic>{})
            as Map<String, dynamic>;
    return TwoFactorSetup(
        data['secret'] as String, data['otpauth_uri'] as String);
  }

  /// Returns the one-time recovery codes. They are shown once.
  Future<List<String>> twoFactorEnable(String code) async {
    final data = await _call('POST', '/auth/2fa/enable', body: {'code': code})
        as Map<String, dynamic>;
    return (data['recovery_codes'] as List).cast<String>();
  }

  Future<void> twoFactorDisable(String password, String code) =>
      _call('POST', '/auth/2fa/disable',
          body: {'password': password, 'code': code});

  Future<void> setMpin(String password, String mpin) =>
      _call('PUT', '/auth/mpin', body: {'password': password, 'mpin': mpin});

  Future<void> verifyMpin(String mpin) =>
      _call('POST', '/auth/mpin/verify', body: {'mpin': mpin});

  Future<String> myEmail() async =>
      ((await _call('GET', '/me')) as Map<String, dynamic>)['email'] as String;

  // ---- accounts ----

  Future<List<Account>> accounts() async =>
      ((await _call('GET', '/accounts')) as List)
          .cast<Map<String, dynamic>>()
          .map(Account.fromJson)
          .toList();

  Future<Account> openAccount(String name, String currency) async =>
      Account.fromJson(await _call('POST', '/accounts',
          body: {'owner': name, 'currency': currency}) as Map<String, dynamic>);

  Future<StatementPage> statement(String accountId,
      {int limit = 30, int? before}) async {
    final query = '?limit=$limit${before == null ? '' : '&before=$before'}';
    final data = await _call('GET', '/accounts/$accountId/transactions$query')
        as Map<String, dynamic>;
    final list = (data['transactions'] as List)
        .cast<Map<String, dynamic>>()
        .map(Txn.fromJson)
        .toList();
    return StatementPage(list, (data['next_before'] as num?)?.toInt());
  }

  /// The statement as a PDF file (the latest transactions, up to 200). Throws [ApiException] like every other call.
  Future<Uint8List> statementPdf(String accountId, {int limit = 200}) async {
    final request = http.Request(
        'GET', _uri('/accounts/$accountId/statement.pdf?limit=$limit'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    http.Response response;
    try {
      response = await http.Response.fromStream(
          await _http.send(request).timeout(timeout));
    } on TimeoutException {
      throw ApiException(0,
          'The bank did not answer in time. Check your connection and try again.');
    } on Object {
      throw ApiException(
          0, 'Could not reach the bank. Check your connection and try again.');
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }
    String? message;
    try {
      final data = jsonDecode(response.body);
      if (data is Map) message = data['error'] as String?;
    } on FormatException {
      message = null;
    }
    throw ApiException(
        response.statusCode, _friendly(response.statusCode, message));
  }

  // ---- moving money ----

  /// [idempotencyKey]: keep the SAME key when retrying after a bad connection, so the money moves once.
  Future<TransferResult> transfer(
          {required String from,
          required String to,
          required int amountMinor,
          required String idempotencyKey,
          String? mpin}) async =>
      TransferResult.fromJson(await _call('POST', '/transfers', body: {
        'from': from,
        'to': to,
        'amount_minor': amountMinor,
        'idempotency_key': idempotencyKey,
        if (mpin != null) 'mpin': mpin
      }) as Map<String, dynamic>);

  Future<UpiSession> createUpiSession(
          String accountId, int amountMinor) async =>
      UpiSession.fromJson(await _call('POST', '/upi/sessions',
              body: {'account_id': accountId, 'amount_minor': amountMinor})
          as Map<String, dynamic>);

  Future<UpiSession> upiSession(String id) async => UpiSession.fromJson(
      await _call('GET', '/upi/sessions/$id') as Map<String, dynamic>);
}
