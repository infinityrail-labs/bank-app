/// The total-balance panel with the balance line.
library;

import 'package:flutter/material.dart' hide Flow;
import '../../api/bank_api.dart';
import '../../api/money.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../aurora.dart';
import '../insights.dart';
import '../widgets.dart';

/// The big "total balance" panel with the balance line of the selected account.
class BalanceHero extends StatelessWidget {
  const BalanceHero(
      {super.key,
      required this.accounts,
      required this.selected,
      required this.series,
      required this.flow});

  final List<Account> accounts;
  final Account selected;
  final List<double> series;
  final Flow flow;

  @override
  Widget build(BuildContext context) {
    final totals = <String, ({int minor, int digits})>{};
    for (final a in accounts.where((a) => !a.isClosed)) {
      final t = totals[a.currency];
      totals[a.currency] =
          (minor: (t?.minor ?? 0) + a.balanceMinor, digits: a.digits);
    }
    final net = flow.incomingMinor - flow.outgoingMinor;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(Sp.x5, Sp.x5, Sp.x5, Sp.x4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text('Total balance',
                  style: context.text.labelMedium
                      ?.copyWith(color: context.scheme.onSurfaceVariant))),
          const SizedBox(width: Sp.x2),
          StatusChip(
            '${net >= 0 ? '+' : '-'}${formatMinor(net.abs(), selected.digits, currency: selected.currency, showCurrency: false)} this week',
            tone: net >= 0 ? Tone.success : Tone.neutral,
            icon: net >= 0 ? Icons.trending_up : Icons.trending_down,
          ),
        ]),
        const SizedBox(height: Sp.x3),
        Wrap(
            spacing: Sp.x6,
            runSpacing: Sp.x1,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              for (final e in totals.entries)
                CountUpText(
                    minor: e.value.minor,
                    digits: e.value.digits,
                    currency: e.key,
                    style: context.text.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()])),
            ]),
        const SizedBox(height: Sp.x4),
        Sparkline(values: series, height: 84),
        const SizedBox(height: Sp.x1),
        Text('Balance of ${selected.owner}', style: context.text.bodySmall),
      ]),
    );
  }
}
