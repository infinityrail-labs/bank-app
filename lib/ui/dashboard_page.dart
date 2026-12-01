// The Home screen: your balance, your cards, quick buttons, and recent activity.

import 'package:flutter/material.dart' hide Flow;
import 'package:provider/provider.dart';
import '../api/bank_api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'accounts_page.dart';
import 'common.dart';
import 'insights.dart';
import 'widgets.dart';
import 'dashboard/account_carousel.dart';
import 'dashboard/balance_hero.dart';
import 'dashboard/open_account_dialog.dart';
import 'dashboard/quick_actions.dart';
import 'dashboard/recent_activity.dart';
import 'dashboard/week_flow_card.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage(
      {super.key, required this.onSend, required this.onAddMoney});

  final VoidCallback onSend;
  final VoidCallback onAddMoney;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selected = 0;

  Future<void> openAccountDialog(BuildContext context) =>
      showOpenAccountDialog(context);

  void _openDetail(Account account) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => AccountDetailPage(account: account)));

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1100;
    final accounts = state.accounts;
    final selected = accounts.isEmpty
        ? null
        : accounts[_selected.clamp(0, accounts.length - 1)];
    final now = DateTime.now();

    final header = Padding(
      padding: const EdgeInsets.only(bottom: Sp.x5),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${greeting(now)}, ${firstName(state.email)}',
            style: context.text.headlineMedium),
        const SizedBox(height: Sp.x1),
        Text("Here's where your money is today.",
            style: context.text.bodyMedium
                ?.copyWith(color: context.scheme.onSurfaceVariant)),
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
        action: OutlinedButton.icon(
            onPressed: () => openAccountDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Open your first account')),
      );
    } else {
      final history = state.history[selected!.id] ?? const <Txn>[];
      final flow = weeklyFlow(history, now, digits: selected.digits);
      final left = <Widget>[
        BalanceHero(
            accounts: accounts,
            selected: selected,
            series: balanceSeries(selected, history),
            flow: flow),
        const SizedBox(height: Sp.x6),
        AccountsHeader(onOpen: () => openAccountDialog(context)),
        AccountCarousel(
            accounts: accounts,
            selected: _selected,
            wide: wide,
            onChanged: (i) => setState(() => _selected = i),
            onOpen: _openDetail),
        const SizedBox(height: Sp.x5),
        QuickActions(
            onSend: widget.onSend,
            onAddMoney: widget.onAddMoney,
            onStatement: () => _openDetail(selected),
            onNew: () => openAccountDialog(context)),
        const SizedBox(height: Sp.x6),
        WeekFlowCard(flow: flow, account: selected),
      ];
      final right =
          RecentActivity(items: state.recent(), loading: state.history.isEmpty);
      body = wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  flex: 3,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: left)),
              const SizedBox(width: Sp.x6),
              SizedBox(width: 380, child: right),
            ])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [...left, const SizedBox(height: Sp.x6), right]);
    }

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: pagePadding(context),
        children: [
          Constrained(
              maxWidth: wide ? 1240 : 760,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [header, body])),
        ],
      ),
    );
  }
}
