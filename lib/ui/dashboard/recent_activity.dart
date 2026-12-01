/// The latest transactions across all accounts.
library;

import 'package:flutter/material.dart' hide Flow;
import '../../api/bank_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../aurora.dart';
import '../insights.dart';
import '../txn_row.dart';
import '../widgets.dart';

class RecentActivity extends StatelessWidget {
  const RecentActivity({super.key, required this.items, required this.loading});

  final List<({Account account, Txn txn})> items;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x5, Sp.x5, Sp.x5, Sp.x2),
            child: Text('Recent activity', style: context.text.titleMedium)),
        if (items.isEmpty && loading)
          const Padding(
              padding: EdgeInsets.all(Sp.x5),
              child: Column(children: [
                Skeleton(height: 18),
                SizedBox(height: Sp.x4),
                Skeleton(height: 18),
                SizedBox(height: Sp.x4),
                Skeleton(height: 18)
              ]))
        else if (items.isEmpty)
          const EmptyState(
              icon: Icons.bolt_outlined,
              title: 'Nothing yet',
              message: 'Your latest transactions will appear here.')
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(),
            TxnRow(
                txn: items[i].txn,
                account: items[i].account,
                subtitle:
                    '${items[i].account.owner} · ${relativeTime(items[i].txn.createdAt, now)}'),
          ],
        const SizedBox(height: Sp.x2),
      ]),
    );
  }
}
