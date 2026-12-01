import 'package:flutter/material.dart' hide Flow;
import 'package:provider/provider.dart';

import '../api/bank_api.dart';
import '../api/money.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'accounts_page.dart';
import 'aurora.dart';
import 'common.dart';
import 'insights.dart';
import 'txn_row.dart';
import 'widgets.dart';

/// Home. Your accounts as swipeable bank cards, a live balance line, the week's money flow, and recent activity.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.onSend, required this.onAddMoney});

  final VoidCallback onSend;
  final VoidCallback onAddMoney;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selected = 0;

  Future<void> openAccountDialog(BuildContext context) => showOpenAccountDialog(context);

  void _openDetail(Account account) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AccountDetailPage(account: account)));

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1100;
    final accounts = state.accounts;
    final selected = accounts.isEmpty ? null : accounts[_selected.clamp(0, accounts.length - 1)];
    final now = DateTime.now();

    final header = Padding(
      padding: const EdgeInsets.only(bottom: Sp.x5),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${greeting(now)}, ${firstName(state.email)}', style: context.text.headlineMedium),
        const SizedBox(height: Sp.x1),
        Text("Here's where your money is today.", style: context.text.bodyMedium?.copyWith(color: context.scheme.onSurfaceVariant)),
      ]),
    );

    Widget body;
    if (state.loadingAccounts && accounts.isEmpty) {
      body = const AccountsSkeleton();
    } else if (accounts.isEmpty) {
      body = EmptyState(
        icon: Icons.account_balance_wallet_outlined,
        title: 'You have no accounts yet.',
        message: 'Open one to get started.',
        action: OutlinedButton.icon(onPressed: () => openAccountDialog(context), icon: const Icon(Icons.add), label: const Text('Open your first account')),
      );
    } else {
      final history = state.history[selected!.id] ?? const <Txn>[];
      final flow = weeklyFlow(history, now, digits: selected.digits);
      final left = <Widget>[
        _Hero(accounts: accounts, selected: selected, series: balanceSeries(selected, history), flow: flow),
        const SizedBox(height: Sp.x6),
        _CardsHeader(onOpen: () => openAccountDialog(context)),
        _Carousel(accounts: accounts, selected: _selected, wide: wide, onChanged: (i) => setState(() => _selected = i), onOpen: _openDetail),
        const SizedBox(height: Sp.x5),
        _Actions(onSend: widget.onSend, onAddMoney: widget.onAddMoney, onStatement: () => _openDetail(selected), onNew: () => openAccountDialog(context)),
        const SizedBox(height: Sp.x6),
        _FlowCard(flow: flow, account: selected),
      ];
      final right = _Activity(items: state.recent(), loading: state.history.isEmpty);
      body = wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left)),
              const SizedBox(width: Sp.x6),
              SizedBox(width: 380, child: right),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...left, const SizedBox(height: Sp.x6), right]);
    }

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: pagePadding(context),
        children: [
          Constrained(maxWidth: wide ? 1240 : 760, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [header, body])),
        ],
      ),
    );
  }
}

/// The big "total balance" panel with the balance line of the selected account.
class _Hero extends StatelessWidget {
  const _Hero({required this.accounts, required this.selected, required this.series, required this.flow});

  final List<Account> accounts;
  final Account selected;
  final List<double> series;
  final Flow flow;

  @override
  Widget build(BuildContext context) {
    final totals = <String, ({int minor, int digits})>{};
    for (final a in accounts.where((a) => !a.isClosed)) {
      final t = totals[a.currency];
      totals[a.currency] = (minor: (t?.minor ?? 0) + a.balanceMinor, digits: a.digits);
    }
    final net = flow.incomingMinor - flow.outgoingMinor;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(Sp.x5, Sp.x5, Sp.x5, Sp.x4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Total balance', style: context.text.labelMedium?.copyWith(color: context.scheme.onSurfaceVariant))),
          const SizedBox(width: Sp.x2),
          StatusChip(
            '${net >= 0 ? '+' : '-'}${formatMinor(net.abs(), selected.digits, currency: selected.currency, showCurrency: false)} this week',
            tone: net >= 0 ? Tone.success : Tone.neutral,
            icon: net >= 0 ? Icons.trending_up : Icons.trending_down,
          ),
        ]),
        const SizedBox(height: Sp.x3),
        Wrap(spacing: Sp.x6, runSpacing: Sp.x1, crossAxisAlignment: WrapCrossAlignment.end, children: [
          for (final e in totals.entries) CountUpText(minor: e.value.minor, digits: e.value.digits, currency: e.key, style: context.text.headlineMedium?.copyWith(fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
        const SizedBox(height: Sp.x4),
        Sparkline(values: series, height: 84),
        const SizedBox(height: Sp.x1),
        Text('Balance of ${selected.owner}', style: context.text.bodySmall),
      ]),
    );
  }
}

class _CardsHeader extends StatelessWidget {
  const _CardsHeader({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Sp.x3),
        child: Row(children: [
          Expanded(child: Text('Your accounts', style: context.text.titleLarge, overflow: TextOverflow.ellipsis)),
          TextButton.icon(onPressed: onOpen, icon: const Icon(Icons.add, size: 18), label: const Text('Open account')),
        ]),
      );
}

/// Swipe sideways through your accounts, drawn as bank cards. The centred card is "selected".
class _Carousel extends StatefulWidget {
  const _Carousel({required this.accounts, required this.selected, required this.wide, required this.onChanged, required this.onOpen});

  final List<Account> accounts;
  final int selected;
  final bool wide;
  final ValueChanged<int> onChanged;
  final ValueChanged<Account> onOpen;

  @override
  State<_Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<_Carousel> {
  late final PageController _controller = PageController(viewportFraction: widget.wide ? 0.62 : 0.9, initialPage: widget.selected);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        height: 228,
        child: PageView.builder(
          controller: _controller,
          itemCount: widget.accounts.length,
          onPageChanged: widget.onChanged,
          padEnds: !widget.wide,
          clipBehavior: widget.wide ? Clip.hardEdge : Clip.none,
          itemBuilder: (context, i) {
            final a = widget.accounts[i];
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final page = _controller.hasClients && _controller.position.haveDimensions ? (_controller.page ?? widget.selected.toDouble()) : widget.selected.toDouble();
                final t = (1 - (page - i).abs()).clamp(0.0, 1.0);
                return Transform.scale(scale: 0.93 + 0.07 * t, child: Opacity(opacity: 0.6 + 0.4 * t, child: child));
              },
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.x2), child: _CardFace(account: a, onTap: () => widget.onOpen(a))),
            );
          },
        ),
      ),
      const SizedBox(height: Sp.x3),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < widget.accounts.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == widget.selected ? 22 : 6,
            height: 6,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), gradient: i == widget.selected ? Aurora.signature : null, color: i == widget.selected ? null : context.scheme.outline),
          ),
      ]),
    ]);
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({required this.account, required this.onTap});

  final Account account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final soft = Colors.white.withValues(alpha: 0.85);
    return AccountCardFace(
      gradient: accountGradient(account.currency),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(account.owner, style: text.titleMedium?.copyWith(color: Colors.white), overflow: TextOverflow.ellipsis)),
          if (account.isFrozen) const Padding(padding: EdgeInsets.only(right: Sp.x2), child: StatusChip('Frozen', tone: Tone.danger, icon: Icons.ac_unit)),
          if (account.isClosed) const Padding(padding: EdgeInsets.only(right: Sp.x2), child: StatusChip('Closed')),
          Text(account.currency, style: text.labelLarge?.copyWith(color: Colors.white)),
        ]),
        const SizedBox(height: Sp.x3),
        const CardChip(),
        const Spacer(),
        Text('Available balance', style: text.bodySmall?.copyWith(color: soft)),
        KeyedSubtree(
          key: Key('balance-${account.id}'),
          child: CountUpText(minor: account.balanceMinor, digits: account.digits, currency: account.currency, style: text.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        const SizedBox(height: Sp.x1),
        Text('•••• •••• •••• ${account.id.substring(0, 4)}', style: text.bodySmall?.copyWith(color: soft, letterSpacing: 2)),
      ]),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.onSend, required this.onAddMoney, required this.onStatement, required this.onNew});

  final VoidCallback onSend;
  final VoidCallback onAddMoney;
  final VoidCallback onStatement;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Center(child: OrbAction(icon: Icons.north_east, label: 'Send', onTap: onSend, highlight: true))),
        Expanded(child: Center(child: OrbAction(icon: Icons.add, label: 'Add money', onTap: onAddMoney))),
        Expanded(child: Center(child: OrbAction(icon: Icons.receipt_long_outlined, label: 'Statement', onTap: onStatement))),
        Expanded(child: Center(child: OrbAction(icon: Icons.add_card_outlined, label: 'New account', onTap: onNew))),
      ]);
}

class _FlowCard extends StatelessWidget {
  const _FlowCard({required this.flow, required this.account});

  final Flow flow;
  final Account account;

  @override
  Widget build(BuildContext context) {
    Widget legend(Color color, String label, int minor) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: Sp.x2),
          Text('$label ${formatMinor(minor, account.digits, currency: account.currency, showCurrency: false)}', style: context.text.bodySmall),
        ]);
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('This week', style: context.text.titleMedium),
        const SizedBox(height: Sp.x1),
        Text('Money in and out of ${account.owner}', style: context.text.bodySmall),
        const SizedBox(height: Sp.x4),
        FlowBars(incoming: flow.incoming, outgoing: flow.outgoing, labels: flow.labels),
        const SizedBox(height: Sp.x3),
        Wrap(spacing: Sp.x5, runSpacing: Sp.x1, children: [legend(Aurora.moneyIn, 'In', flow.incomingMinor), legend(Aurora.moneyOut, 'Out', flow.outgoingMinor)]),
      ]),
    );
  }
}

class _Activity extends StatelessWidget {
  const _Activity({required this.items, required this.loading});

  final List<({Account account, Txn txn})> items;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(Sp.x5, Sp.x5, Sp.x5, Sp.x2), child: Text('Recent activity', style: context.text.titleMedium)),
        if (items.isEmpty && loading)
          const Padding(padding: EdgeInsets.all(Sp.x5), child: Column(children: [Skeleton(height: 18), SizedBox(height: Sp.x4), Skeleton(height: 18), SizedBox(height: Sp.x4), Skeleton(height: 18)]))
        else if (items.isEmpty)
          const EmptyState(icon: Icons.bolt_outlined, title: 'Nothing yet', message: 'Your latest transactions will appear here.')
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(),
            TxnRow(txn: items[i].txn, account: items[i].account, subtitle: '${items[i].account.owner} · ${relativeTime(items[i].txn.createdAt, now)}'),
          ],
        const SizedBox(height: Sp.x2),
      ]),
    );
  }
}

/// The dialog that opens an account. Used from Home and from the command palette.
Future<void> showOpenAccountDialog(BuildContext context) async {
  final name = TextEditingController();
  var currency = 'INR';
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Open an account'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Name for this account', hintText: 'Savings')),
            const SizedBox(height: Sp.x4),
            DropdownButtonFormField<String>(
              initialValue: currency,
              decoration: const InputDecoration(labelText: 'Currency'),
              items: [for (final c in supportedCurrencies) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => setState(() => currency = v ?? currency),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Open')),
        ],
      ),
    ),
  );
  if (ok != true || name.text.trim().isEmpty || !context.mounted) return;
  try {
    await context.read<AppState>().openAccount(name.text.trim(), currency);
  } catch (e) {
    if (context.mounted) showApiError(context, e);
  }
}
