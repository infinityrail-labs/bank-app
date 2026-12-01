// "Send money": choose from and to, type an amount, confirm, and enter the MPIN if one is set.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/bank_api.dart';
import '../api/money.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'security_ui.dart';
import 'widgets.dart';

/// Send money from one of your accounts to another of yours, or to any account by its id.
class SendMoneyPage extends StatefulWidget {
  const SendMoneyPage({super.key});

  @override
  State<SendMoneyPage> createState() => _SendMoneyPageState();
}

class _SendMoneyPageState extends State<SendMoneyPage> {
  static const _other = 'other';
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _otherId = TextEditingController();
  String? _from;
  String _to = _other;
  bool _busy = false;
  String? _error;
  TransferResult? _done;
  // One key per intended payment. If the connection drops and the person taps Send again, the SAME key
  // goes out, so the bank recognises the retry and the money moves once. A changed form gets a new key.
  String? _key;

  @override
  void dispose() {
    _amount.dispose();
    _otherId.dispose();
    super.dispose();
  }

  Account? _account(List<Account> all, String? id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// What happens when "Send" is pressed, in plain words:
  ///   1. Ask "Send money?" with the amount, so nothing goes by accident.
  ///   2. If the person has set an MPIN, ask for it.
  ///   3. Send the request to the bank with a unique key. If the connection drops and the person presses Send
  ///      again, the SAME key is used, so the bank knows it is a retry and the money moves only once.
  ///   4. Show "Sent", or the bank's own explanation if it said no.
  Future<void> _send(AppState state, Account from, String toId) async {
    final minor = parseMajor(_amount.text, from.digits)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send money?'),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(formatMinor(minor, from.digits, currency: from.currency),
                  style: context.text.headlineSmall),
              const SizedBox(height: Sp.x3),
              KeyValueRow('From', from.owner),
              KeyValueRow('To', 'Account ${toId.substring(0, 8)}…'),
            ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Send')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    String? mpin;
    if (state.security?.mpinSet ?? false) {
      mpin = await askMpin(context, title: 'Confirm with your MPIN');
      if (mpin == null || !mounted) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _key ??= state.api.newKey();
      final result = await state.api.transfer(
          from: from.id,
          to: toId,
          amountMinor: minor,
          idempotencyKey: _key!,
          mpin: mpin);
      await state.refresh();
      if (mounted) {
        setState(() {
          _done = result;
          _key = null;
          _amount.clear();
          _otherId.clear();
        });
      }
    } on ApiException catch (e) {
      // Keep _key when the answer is unknown (no connection or a server fault): a retry must be recognised.
      final definitelyNotDone = e.status >= 400 && e.status < 500;
      if (definitelyNotDone) _key = null;
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  int _digits(AppState state, String currency) {
    for (final a in state.accounts) {
      if (a.currency == currency) return a.digits;
    }
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final usable = state.accounts.where((a) => !a.isClosed).toList();
    final from =
        _account(usable, _from) ?? (usable.isEmpty ? null : usable.first);

    Widget page(Widget child) => ListView(
        padding: pagePadding(context), children: [Constrained(child: child)]);

    if (_done != null) {
      final r = _done!;
      final debited = formatMinor(
          r.debitedMinor, _digits(state, r.fromCurrency),
          currency: r.fromCurrency);
      final credited = formatMinor(
          r.creditedMinor, _digits(state, r.toCurrency),
          currency: r.toCurrency);
      return page(AppCard(
        padding: const EdgeInsets.all(Sp.x8),
        child: Column(children: [
          const IconBadge(Icons.check, tone: Tone.success, size: 72),
          const SizedBox(height: Sp.x4),
          Text('Sent', style: context.text.headlineSmall),
          const SizedBox(height: Sp.x1),
          Text(
              r.fromCurrency == r.toCurrency
                  ? debited
                  : '$debited became $credited',
              style: context.text.bodyLarge,
              textAlign: TextAlign.center),
          const SizedBox(height: Sp.x6),
          FilledButton(
              onPressed: () => setState(() => _done = null),
              child: const Text('Send another')),
        ]),
      ));
    }

    if (from == null) {
      return page(const AppCard(
          child: EmptyState(
              icon: Icons.send_outlined,
              title: 'Open an account first.',
              message: 'You need an account to send money from.')));
    }

    return page(AppCard(
      child: Form(
        key: _form,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SectionHeader('Send money',
              subtitle: 'Move money between accounts'),
          if (_error != null) ...[
            Notice(_error!),
            const SizedBox(height: Sp.x4)
          ],
          DropdownButtonFormField<String>(
            initialValue: from.id,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'From'),
            items: [
              for (final a in usable)
                DropdownMenuItem(
                    value: a.id,
                    child: Text('${a.owner} · ${a.balanceText}',
                        overflow: TextOverflow.ellipsis))
            ],
            onChanged: (v) => setState(() {
              _from = v;
              _key = null;
            }),
          ),
          const SizedBox(height: Sp.x4),
          DropdownButtonFormField<String>(
            initialValue: _to,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'To'),
            items: [
              for (final a in usable.where((a) => a.id != from.id))
                DropdownMenuItem(
                    value: a.id, child: Text('My account: ${a.owner}')),
              const DropdownMenuItem(
                  value: _other,
                  child: Text('Someone else (enter account id)')),
            ],
            onChanged: (v) => setState(() {
              _to = v ?? _other;
              _key = null;
            }),
          ),
          if (_to == _other) ...[
            const SizedBox(height: Sp.x4),
            TextFormField(
              controller: _otherId,
              decoration: const InputDecoration(
                  labelText: 'Their account id',
                  hintText: '8 characters or the full id',
                  prefixIcon: Icon(Icons.tag)),
              onChanged: (_) => _key = null,
              validator: (v) => RegExp(
                          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$')
                      .hasMatch((v ?? '').trim())
                  ? null
                  : 'Enter the full account id (it looks like 1a2b3c4d-....)',
            ),
          ],
          const SizedBox(height: Sp.x4),
          TextFormField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
                labelText: 'Amount',
                suffixText: from.currency,
                helperText: 'Available: ${from.balanceText}'),
            onChanged: (_) => _key = null,
            validator: (v) {
              final minor = parseMajor(v ?? '', from.digits);
              if (minor == null) {
                return 'Enter an amount like ${from.digits == 0 ? '250' : '250.00'}';
              }
              if (minor > from.balanceMinor) {
                return 'That is more than your balance';
              }
              return null;
            },
          ),
          const SizedBox(height: Sp.x6),
          FilledButton.icon(
            onPressed: _busy || from.isFrozen
                ? null
                : () {
                    if (!_form.currentState!.validate()) return;
                    _send(
                        state,
                        from,
                        _to == _other
                            ? _otherId.text.trim().toLowerCase()
                            : _to);
                  },
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send),
            label: const Text('Send'),
          ),
          if (from.isFrozen)
            const Padding(
                padding: EdgeInsets.only(top: Sp.x3),
                child: Notice(
                    'This account is frozen, so it cannot send money.',
                    tone: Tone.warning)),
        ]),
      ),
    ));
  }
}
