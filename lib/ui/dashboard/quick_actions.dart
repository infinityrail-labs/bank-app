/// The row of round shortcut buttons.
library;

import 'package:flutter/material.dart' hide Flow;
import '../aurora.dart';

class QuickActions extends StatelessWidget {
  const QuickActions(
      {super.key,
      required this.onSend,
      required this.onAddMoney,
      required this.onStatement,
      required this.onNew});

  final VoidCallback onSend;
  final VoidCallback onAddMoney;
  final VoidCallback onStatement;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child: Center(
                child: OrbAction(
                    icon: Icons.north_east,
                    label: 'Send',
                    onTap: onSend,
                    highlight: true))),
        Expanded(
            child: Center(
                child: OrbAction(
                    icon: Icons.add, label: 'Add money', onTap: onAddMoney))),
        Expanded(
            child: Center(
                child: OrbAction(
                    icon: Icons.receipt_long_outlined,
                    label: 'Statement',
                    onTap: onStatement))),
        Expanded(
            child: Center(
                child: OrbAction(
                    icon: Icons.add_card_outlined,
                    label: 'New account',
                    onTap: onNew))),
      ]);
}
