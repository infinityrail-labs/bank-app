// One account: its card on top, and below it every transaction, grouped by day.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/bank_api.dart';
import '../api/money.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'aurora.dart';
import 'common.dart';
import 'txn_row.dart';
import 'widgets.dart';

/// One account: its card, a balance line, and the full statement grouped by day.
class AccountDetailPage extends StatefulWidget {
  const AccountDetailPage({super.key, required this.account});

  final Account account;

  @override
  State<AccountDetailPage> createState() => _AccountDetailPageState();
}

class _AccountDetailPageState extends State<AccountDetailPage> {
  final List<Txn> _items = [];
  int? _next;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  Future<void> _load({bool first = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context
          .read<AppState>()
          .api
          .statement(widget.account.id, before: first ? null : _next);
      if (!mounted) return;
      setState(() {
        if (first) _items.clear();
        _items.addAll(page.transactions);
        _next = page.nextBefore;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// "Today", "Yesterday", or the date.
  String _day(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final text = context.text;
    final groups = <String, List<Txn>>{};
    for (final t in _items) {
      groups.putIfAbsent(_day(t.createdAt), () => []).add(t);
    }

    return AuroraScaffold(
      appBar: AppBar(title: Text(account.owner)),
      body: ListView(padding: pagePadding(context), children: [
        Constrained(
          maxWidth: 720,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AccountCardFace(
              gradient: accountGradient(account.currency),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const CardChip(),
                      const Spacer(),
                      if (account.isFrozen)
                        const Padding(
                            padding: EdgeInsets.only(right: Sp.x2),
                            child: StatusChip('Frozen',
                                tone: Tone.danger, icon: Icons.ac_unit)),
                      Text(account.currency,
                          style:
                              text.labelLarge?.copyWith(color: Colors.white)),
                    ]),
                    const SizedBox(height: Sp.x6),
                    Text('Balance',
                        style: text.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85))),
                    const SizedBox(height: Sp.x1),
                    CountUpText(
                        minor: account.balanceMinor,
                        digits: account.digits,
                        currency: account.currency,
                        style:
                            text.displaySmall?.copyWith(color: Colors.white)),
                    const SizedBox(height: Sp.x3),
                    Text('•••• •••• •••• ${account.id.substring(0, 4)}',
                        style: text.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                            letterSpacing: 2)),
                  ]),
            ),
            if (account.isFrozen) ...[
              const SizedBox(height: Sp.x4),
              Notice(
                  'This account is frozen. Money can arrive, but nothing can be sent.${account.frozenReason == null ? '' : ' Reason: ${account.frozenReason}'}',
                  tone: Tone.warning),
            ],
            const SizedBox(height: Sp.x6),
            const SectionHeader('Statement', subtitle: 'Most recent first'),
            if (_error != null) ...[
              Notice(_error!),
              const SizedBox(height: Sp.x3)
            ],
            if (_loading && _items.isEmpty)
              const AppCard(
                  child: Column(children: [
                Skeleton(height: 18),
                SizedBox(height: Sp.x4),
                Skeleton(height: 18),
                SizedBox(height: Sp.x4),
                Skeleton(height: 18)
              ]))
            else if (_items.isEmpty && _error == null)
              const AppCard(
                  child: EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'No transactions yet.',
                      message:
                          'Money in and out of this account will show up here.')),
            for (final entry in groups.entries) ...[
              Padding(
                  padding: const EdgeInsets.only(top: Sp.x2, bottom: Sp.x2),
                  child: Text(entry.key.toUpperCase(), style: text.labelSmall)),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (var i = 0; i < entry.value.length; i++) ...[
                    if (i > 0) const Divider(),
                    TxnRow(
                      txn: entry.value[i],
                      account: account,
                      subtitle:
                          '${_time(entry.value[i].createdAt)}   Balance ${formatMinor(entry.value[i].balanceAfterMinor, account.digits, currency: account.currency, showCurrency: false)}',
                    ),
                  ],
                ]),
              ),
            ],
            if (_loading && _items.isNotEmpty)
              const Padding(
                  padding: EdgeInsets.all(Sp.x4),
                  child: Center(child: CircularProgressIndicator())),
            if (_next != null && !_loading)
              Padding(
                  padding: const EdgeInsets.only(top: Sp.x4),
                  child: Center(
                      child: OutlinedButton(
                          onPressed: _load, child: const Text('Load older')))),
          ]),
        ),
      ]),
    );
  }
}
