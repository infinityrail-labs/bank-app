// One line in a list of transactions: an icon, what happened, when, and the amount.

import 'package:flutter/material.dart';

import '../api/bank_api.dart';
import '../api/money.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'widgets.dart';

/// One line of a statement or the activity feed: a tinted arrow, what happened, and the amount.
class TxnRow extends StatelessWidget {
  const TxnRow(
      {super.key,
      required this.txn,
      required this.account,
      required this.subtitle});

  final Txn txn;
  final Account account;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final amount = formatMinor(txn.amountMinor, account.digits,
        currency: account.currency, showCurrency: false);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Sp.x4, vertical: Sp.x3),
      child: Row(children: [
        IconBadge(txn.isCredit ? Icons.south_west : Icons.north_east,
            tone: txn.isCredit ? Tone.success : Tone.neutral),
        const SizedBox(width: Sp.x3),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(txn.label,
                style: context.text.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            Text(subtitle,
                style: context.text.bodySmall, overflow: TextOverflow.ellipsis),
          ]),
        ),
        Text(
          '${txn.isCredit ? '+' : '-'}$amount',
          style: context.text.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: txn.isCredit
                  ? context.semantic.success
                  : context.scheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ]),
    );
  }
}
