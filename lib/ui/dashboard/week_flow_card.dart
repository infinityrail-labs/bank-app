/// Money in and out over the last seven days.
library;

import 'package:flutter/material.dart' hide Flow;
import '../../api/bank_api.dart';
import '../../api/money.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../aurora.dart';
import '../insights.dart';

class WeekFlowCard extends StatelessWidget {
  const WeekFlowCard({super.key, required this.flow, required this.account});

  final Flow flow;
  final Account account;

  @override
  Widget build(BuildContext context) {
    Widget legend(Color color, String label, int minor) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: Sp.x2),
          Text(
              '$label ${formatMinor(minor, account.digits, currency: account.currency, showCurrency: false)}',
              style: context.text.bodySmall),
        ]);
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('This week', style: context.text.titleMedium),
        const SizedBox(height: Sp.x1),
        Text('Money in and out of ${account.owner}',
            style: context.text.bodySmall),
        const SizedBox(height: Sp.x4),
        FlowBars(
            incoming: flow.incoming,
            outgoing: flow.outgoing,
            labels: flow.labels),
        const SizedBox(height: Sp.x3),
        Wrap(spacing: Sp.x5, runSpacing: Sp.x1, children: [
          legend(Aurora.moneyIn, 'In', flow.incomingMinor),
          legend(Aurora.moneyOut, 'Out', flow.outgoingMinor)
        ]),
      ]),
    );
  }
}
