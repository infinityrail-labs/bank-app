import 'dart:convert';

import 'package:bank_app/api/bank_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_bank.dart';

void main() {
  test('logging in returns the token, and later calls carry it', () async {
    final bank = FakeBank();
    final api = BankApi(baseUrl: 'http://bank.test/', client: bank.client);
    api.token = await api.login('asha@example.com', 'correct horse battery');
    expect(api.token, 'tok-123');
    final accounts = await api.accounts();
    expect(accounts, hasLength(2));
    expect(
        bank.to('/accounts').single.headers['Authorization'], 'Bearer tok-123');
    expect(
        bank.to('/accounts').single.url.toString(), 'http://bank.test/accounts',
        reason: 'no double slash');
  });

  test('accounts read their balance and status', () async {
    final bank = FakeBank();
    final api = BankApi(
        baseUrl: 'http://bank.test', client: bank.client, token: 'tok-123');
    final first = (await api.accounts()).first;
    expect(first.balanceText, '1,00,000.00 INR');
    expect(first.isFrozen, isFalse);
  });

  test('a wrong password is explained in the bank\'s own words', () async {
    final bank = FakeBank()..loginAllowed = false;
    final api = BankApi(baseUrl: 'http://bank.test', client: bank.client);
    expect(
      api.login('a@example.com', 'nope'),
      throwsA(isA<ApiException>()
          .having((e) => e.message, 'message', 'Wrong email or password')
          .having((e) => e.status, 'status', 401)),
    );
  });

  test('an expired session is recognised so the app can sign out', () async {
    final bank = FakeBank();
    final api = BankApi(
        baseUrl: 'http://bank.test', client: bank.client, token: 'old-token');
    expect(
        api.accounts(),
        throwsA(isA<ApiException>()
            .having((e) => e.isLoggedOut, 'isLoggedOut', true)));
  });

  test('no connection gives a friendly message, never a stack trace', () async {
    final api = BankApi(
        baseUrl: 'http://bank.test',
        client: MockClient(
            (_) async => throw http.ClientException('socket closed')),
        token: 't');
    expect(
        api.accounts(),
        throwsA(isA<ApiException>()
            .having((e) => e.status, 'status', 0)
            .having((e) => e.message, 'message', contains('Could not reach'))));
  });

  test('a server fault never leaks technical detail to the customer', () async {
    final api = BankApi(
        baseUrl: 'http://bank.test',
        client: MockClient((_) async => http.Response(
            '{"error":"database error: connection refused at 10.0.0.5"}', 500)),
        token: 't');
    expect(
      api.accounts(),
      throwsA(isA<ApiException>().having((e) => e.message, 'message',
          allOf(contains('Nothing was changed'), isNot(contains('10.0.0.5'))))),
    );
  });

  test(
      'a transfer sends exactly what the customer meant, with an idempotency key',
      () async {
    final bank = FakeBank();
    final api = BankApi(
        baseUrl: 'http://bank.test', client: bank.client, token: 'tok-123');
    final result = await api.transfer(
        from: 'a', to: 'b', amountMinor: 12345, idempotencyKey: 'key-1');
    expect(result.debitedMinor, 12345);
    final sent =
        jsonDecode(bank.to('/transfers').single.body) as Map<String, dynamic>;
    expect(sent, {
      'from': 'a',
      'to': 'b',
      'amount_minor': 12345,
      'idempotency_key': 'key-1'
    });
  });

  test('statements read credits and debits and the paging cursor', () async {
    final api = BankApi(
        baseUrl: 'http://bank.test',
        client: FakeBank().client,
        token: 'tok-123');
    final page = await api.statement('x');
    expect(page.transactions.map((t) => t.label), ['Sent', 'Money added']);
    expect(page.transactions.map((t) => t.isCredit), [false, true]);
    expect(page.nextBefore, isNull);
  });

  test('UPI sessions are read with their payment link', () async {
    final api = BankApi(
        baseUrl: 'http://bank.test',
        client: FakeBank().client,
        token: 'tok-123');
    final session = await api.createUpiSession('x', 50000);
    expect(session.upiUri, startsWith('upi://pay?pa='));
    expect(session.status, 'pending');
  });
}
