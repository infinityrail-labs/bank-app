// "Add money": type an amount, get a UPI QR code, pay from any UPI app, and watch it arrive.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/bank_api.dart';
import '../api/money.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'widgets.dart';

/// Add money to a rupee account by UPI: pay a QR code or open your UPI app.
/// The account is credited only when the bank confirms the payment, never because the app says so.
class AddMoneyPage extends StatefulWidget {
  const AddMoneyPage({super.key, this.pollEvery = const Duration(seconds: 3)});

  final Duration pollEvery;

  @override
  State<AddMoneyPage> createState() => _AddMoneyPageState();
}

class _AddMoneyPageState extends State<AddMoneyPage> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  String? _accountId;
  bool _busy = false;
  String? _error;
  UpiSession? _session;
  Timer? _poll;

  @override
  void dispose() {
    _poll?.cancel();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _create(AppState state, Account account) async {
    final minor = parseMajor(_amount.text, account.digits)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await state.api.createUpiSession(account.id, minor);
      if (!mounted) return;
      setState(() => _session = session);
      _poll?.cancel();
      _poll = Timer.periodic(widget.pollEvery, (_) => _check(state));
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.status == 503
            ? 'Adding money by UPI is not available right now.'
            : e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check(AppState state) async {
    final current = _session;
    if (current == null) return;
    try {
      final fresh = await state.api.upiSession(current.id);
      if (!mounted) return;
      setState(() => _session = fresh);
      if (fresh.status != 'pending') {
        _poll?.cancel();
        if (fresh.status == 'paid') await state.refresh();
      }
    } on ApiException {
      // A missed check is fine: the next one will catch up.
    }
  }

  Future<void> _openUpiApp(String uri) async {
    final ok =
        await launchUrl(Uri.parse(uri), mode: LaunchMode.externalApplication)
            .catchError((_) => false);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'No UPI app was found on this device. Scan the QR code with your phone instead.')));
    }
  }

  void _reset() {
    _poll?.cancel();
    setState(() {
      _session = null;
      _amount.clear();
      _error = null;
    });
  }

  /// Which of the three steps is current: 0 amount, 1 pay, 2 done.
  int get _step =>
      switch (_session?.status) { null => 0, 'pending' => 1, _ => 2 };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final inr = state.accounts
        .where((a) => a.currency == 'INR' && !a.isClosed)
        .toList();
    final account = inr.where((a) => a.id == _accountId).firstOrNull ??
        (inr.isEmpty ? null : inr.first);

    Widget page(Widget child) => ListView(
        padding: pagePadding(context), children: [Constrained(child: child)]);

    if (account == null) {
      return page(const AppCard(
          child: EmptyState(
              icon: Icons.add_card_outlined,
              title: 'You need an INR account',
              message:
                  'Adding money by UPI works with a rupee account. Open one first.')));
    }
    return page(
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Steps(current: _step),
      const SizedBox(height: Sp.x4),
      _session == null
          ? _entry(state, inr, account)
          : _payment(context, account, _session!),
    ]));
  }

  Widget _entry(AppState state, List<Account> inr, Account account) => AppCard(
        child: Form(
          key: _form,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionHeader('Add money', subtitle: 'Pay with any UPI app'),
            if (_error != null) ...[
              Notice(_error!),
              const SizedBox(height: Sp.x4)
            ],
            DropdownButtonFormField<String>(
              initialValue: account.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Add to'),
              items: [
                for (final a in inr)
                  DropdownMenuItem(
                      value: a.id,
                      child: Text('${a.owner} · ${a.balanceText}',
                          overflow: TextOverflow.ellipsis))
              ],
              onChanged: (v) => setState(() => _accountId = v),
            ),
            const SizedBox(height: Sp.x4),
            TextFormField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Amount',
                  suffixText: 'INR',
                  helperText: 'Up to 1,00,000.00 per payment'),
              validator: (v) {
                final minor = parseMajor(v ?? '', account.digits);
                if (minor == null) return 'Enter an amount like 500.00';
                if (minor > 10000000) {
                  return 'UPI payments are limited to 1,00,000.00';
                }
                return null;
              },
            ),
            const SizedBox(height: Sp.x6),
            FilledButton.icon(
              onPressed: _busy || account.isClosed
                  ? null
                  : () => _form.currentState!.validate()
                      ? _create(state, account)
                      : null,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.qr_code_2),
              label: const Text('Get payment code'),
            ),
          ]),
        ),
      );

  Widget _payment(BuildContext context, Account account, UpiSession s) {
    final amount = formatMinor(s.amountMinor, account.digits, currency: 'INR');
    if (s.status == 'paid') {
      return _result(Icons.check, Tone.success, 'Payment received',
          '$amount was added to ${account.owner}.${s.paidLate ? '\nIt arrived after the code expired, and was still credited.' : ''}');
    }
    if (s.status == 'expired') {
      return _result(
          Icons.timer_off_outlined,
          Tone.warning,
          'This code has expired',
          'If you already paid, the money will still be added when the bank confirms it. Otherwise, start again.');
    }
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Pay $amount',
            textAlign: TextAlign.center, style: context.text.headlineSmall),
        const SizedBox(height: Sp.x1),
        Text('Scan with any UPI app, or open your UPI app from this device.',
            textAlign: TextAlign.center,
            style: context.text.bodyMedium
                ?.copyWith(color: context.scheme.onSurfaceVariant)),
        const SizedBox(height: Sp.x5),
        Center(
          child: Container(
            padding: const EdgeInsets.all(Sp.x4),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(Rad.x2l),
                border: Border.all(color: Tw.indigo200, width: 2),
                boxShadow: Elev.md),
            child: QrImageView(
                data: s.upiUri, size: 220, key: const Key('upi-qr')),
          ),
        ),
        const SizedBox(height: Sp.x5),
        FilledButton.icon(
            onPressed: () => _openUpiApp(s.upiUri),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open UPI app')),
        const SizedBox(height: Sp.x2),
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: s.upiUri));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Payment link copied')));
            }
          },
          icon: const Icon(Icons.copy),
          label: const Text('Copy payment link'),
        ),
        const SizedBox(height: Sp.x3),
        SelectableText(s.upiUri,
            key: const Key('upi-link'),
            textAlign: TextAlign.center,
            style: context.text.bodySmall),
        const SizedBox(height: Sp.x4),
        const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: Sp.x2),
          Flexible(
              child: Text('Waiting for the bank to confirm…',
                  textAlign: TextAlign.center)),
        ]),
        TextButton(onPressed: _reset, child: const Text('Cancel')),
      ]),
    );
  }

  Widget _result(IconData icon, Tone tone, String title, String message) =>
      AppCard(
        padding: const EdgeInsets.all(Sp.x8),
        child: Column(children: [
          IconBadge(icon, tone: tone, size: 72),
          const SizedBox(height: Sp.x4),
          Text(title, style: context.text.headlineSmall),
          const SizedBox(height: Sp.x2),
          Text(message,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium
                  ?.copyWith(color: context.scheme.onSurfaceVariant)),
          const SizedBox(height: Sp.x6),
          FilledButton(onPressed: _reset, child: const Text('Done')),
        ]),
      );
}

/// "1 Amount - 2 Pay - 3 Done", like a Material UI stepper.
class _Steps extends StatelessWidget {
  const _Steps({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    const labels = ['Amount', 'Pay', 'Done'];
    return Row(children: [
      for (var i = 0; i < labels.length; i++) ...[
        if (i > 0)
          Expanded(
              child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: Sp.x2),
                  color: i <= current
                      ? context.scheme.primary
                      : context.scheme.outlineVariant)),
        _StepDot(
            index: i,
            label: labels[i],
            state: i < current ? 2 : (i == current ? 1 : 0)),
      ],
    ]);
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot(
      {required this.index, required this.label, required this.state});

  final int index;
  final String label;

  /// 0 upcoming, 1 current, 2 finished
  final int state;

  @override
  Widget build(BuildContext context) {
    final s = context.scheme;
    final active = state > 0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? s.primary : s.surfaceContainer),
        child: state == 2
            ? Icon(Icons.check, size: 16, color: s.onPrimary)
            : Text('${index + 1}',
                style: context.text.labelMedium?.copyWith(
                    color: active ? s.onPrimary : s.onSurfaceVariant)),
      ),
      const SizedBox(width: Sp.x2),
      Text(label,
          style: context.text.labelLarge
              ?.copyWith(color: active ? s.onSurface : s.onSurfaceVariant)),
    ]);
  }
}
