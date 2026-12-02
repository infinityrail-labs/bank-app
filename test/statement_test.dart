import 'dart:typed_data';

import 'package:bank_app/api/bank_api.dart';
import 'package:bank_app/state/app_state.dart';
import 'package:bank_app/storage/statement_saver.dart';
import 'package:bank_app/storage/stores.dart';
import 'package:bank_app/ui/accounts_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_bank.dart';
import 'widget_test.dart' show pumpPage;

/// A saver that remembers what it was asked to save.
class RecordingSaver implements StatementSaver {
  RecordingSaver({this.result = '/downloads/statement.pdf'});
  String? result;
  final List<({String name, Uint8List bytes})> saved = [];

  @override
  Future<String?> savePdf(String name, Uint8List bytes) async {
    saved.add((name: name, bytes: bytes));
    return result;
  }
}

Future<({AppState state, FakeBank bank, RecordingSaver saver})> withSaver(
    {String? saveResult = '/downloads/statement.pdf'}) async {
  final bank = FakeBank();
  final store = MemoryTokenStore();
  await store.write('tok-123');
  final saver = RecordingSaver(result: saveResult);
  final state = AppState(
      api: BankApi(baseUrl: 'http://bank.test', client: bank.client),
      tokens: store,
      settings: MemorySettingsStore(),
      statements: saver);
  await state.boot();
  return (state: state, bank: bank, saver: saver);
}

void main() {
  group('statement PDF', () {
    test('the app asks the bank for the PDF and saves exactly those bytes',
        () async {
      final s = await withSaver();
      final account = s.state.accounts.first;
      final where = await s.state.downloadStatement(account);
      expect(where, '/downloads/statement.pdf');
      expect(s.saver.saved, hasLength(1));
      expect(s.saver.saved.single.bytes, s.bank.statementPdfBytes);
      expect(s.saver.saved.single.name, startsWith('statement-INR-'));
      expect(
          s.bank.requests.any((r) =>
              r.url.path == '/accounts/${account.id}/statement.pdf' &&
              r.headers['Authorization'] == 'Bearer tok-123'),
          isTrue,
          reason: 'it is the signed-in customer asking');
    });

    test('a bank refusal is passed on and nothing is saved', () async {
      final s = await withSaver();
      s.bank.statementPdfFails = true;
      await expectLater(
          s.state.downloadStatement(s.state.accounts.first),
          throwsA(isA<ApiException>()
              .having((e) => e.message, 'message', 'Account not found')));
      expect(s.saver.saved, isEmpty);
    });

    test('a device that cannot save says so in plain words', () async {
      final s = await withSaver(saveResult: null);
      await expectLater(
          s.state.downloadStatement(s.state.accounts.first),
          throwsA(isA<StateError>().having(
              (e) => e.message, 'message', contains('could not be saved'))));
    });

    testWidgets('the PDF button on an account saves and tells the person where',
        (tester) async {
      final s = await withSaver();
      await pumpPage(
          tester, s.state, AccountDetailPage(account: s.state.accounts.first));
      await tester.tap(find.byKey(const Key('download-statement')));
      await tester.pumpAndSettle();
      expect(s.saver.saved, hasLength(1));
      expect(find.text('Statement saved: /downloads/statement.pdf'),
          findsOneWidget);
    });

    testWidgets('when the bank refuses, the person sees its message',
        (tester) async {
      final s = await withSaver();
      s.bank.statementPdfFails = true;
      await pumpPage(
          tester, s.state, AccountDetailPage(account: s.state.accounts.first));
      await tester.tap(find.byKey(const Key('download-statement')));
      await tester.pumpAndSettle();
      expect(find.text('Account not found'), findsOneWidget);
      expect(s.saver.saved, isEmpty);
    });
  });
}
