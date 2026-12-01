/// Your accounts as swipeable bank cards.
library;

import 'package:flutter/material.dart' hide Flow;
import '../../api/bank_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../aurora.dart';
import '../widgets.dart';

class AccountsHeader extends StatelessWidget {
  const AccountsHeader({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Sp.x3),
        child: Row(children: [
          Expanded(
              child: Text('Your accounts',
                  style: context.text.titleLarge,
                  overflow: TextOverflow.ellipsis)),
          TextButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Open account')),
        ]),
      );
}

/// Swipe sideways through your accounts, drawn as bank cards. The centred card is "selected".
class AccountCarousel extends StatefulWidget {
  const AccountCarousel(
      {super.key,
      required this.accounts,
      required this.selected,
      required this.wide,
      required this.onChanged,
      required this.onOpen});

  final List<Account> accounts;
  final int selected;
  final bool wide;
  final ValueChanged<int> onChanged;
  final ValueChanged<Account> onOpen;

  @override
  State<AccountCarousel> createState() => _AccountCarouselState();
}

class _AccountCarouselState extends State<AccountCarousel> {
  late final PageController _controller = PageController(
      viewportFraction: widget.wide ? 0.62 : 0.9, initialPage: widget.selected);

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
                final page = _controller.hasClients &&
                        _controller.position.haveDimensions
                    ? (_controller.page ?? widget.selected.toDouble())
                    : widget.selected.toDouble();
                final t = (1 - (page - i).abs()).clamp(0.0, 1.0);
                return Transform.scale(
                    scale: 0.93 + 0.07 * t,
                    child: Opacity(opacity: 0.6 + 0.4 * t, child: child));
              },
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x2),
                  child: AccountCardView(
                      account: a, onTap: () => widget.onOpen(a))),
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
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                gradient: i == widget.selected ? Aurora.signature : null,
                color: i == widget.selected ? null : context.scheme.outline),
          ),
      ]),
    ]);
  }
}

class AccountCardView extends StatelessWidget {
  const AccountCardView(
      {super.key, required this.account, required this.onTap});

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
          Expanded(
              child: Text(account.owner,
                  style: text.titleMedium?.copyWith(color: Colors.white),
                  overflow: TextOverflow.ellipsis)),
          if (account.isFrozen)
            const Padding(
                padding: EdgeInsets.only(right: Sp.x2),
                child: StatusChip('Frozen',
                    tone: Tone.danger, icon: Icons.ac_unit)),
          if (account.isClosed)
            const Padding(
                padding: EdgeInsets.only(right: Sp.x2),
                child: StatusChip('Closed')),
          Text(account.currency,
              style: text.labelLarge?.copyWith(color: Colors.white)),
        ]),
        const SizedBox(height: Sp.x3),
        const CardChip(),
        const Spacer(),
        Text('Available balance', style: text.bodySmall?.copyWith(color: soft)),
        KeyedSubtree(
          key: Key('balance-${account.id}'),
          child: CountUpText(
              minor: account.balanceMinor,
              digits: account.digits,
              currency: account.currency,
              style: text.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        const SizedBox(height: Sp.x1),
        Text('•••• •••• •••• ${account.id.substring(0, 4)}',
            style: text.bodySmall?.copyWith(color: soft, letterSpacing: 2)),
      ]),
    );
  }
}
