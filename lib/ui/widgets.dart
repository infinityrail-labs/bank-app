/// Reusable pieces in the Tailwind / Material UI style. Screens are assembled from these, so a design change
/// is made once.
library;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'aurora.dart';

enum Tone { success, warning, danger, info, neutral }

({Color fg, Color bg}) toneColors(BuildContext context, Tone tone) {
  final c = context.semantic;
  final s = context.scheme;
  return switch (tone) {
    Tone.success => (fg: c.success, bg: c.successSoft),
    Tone.warning => (fg: c.warning, bg: c.warningSoft),
    Tone.danger => (fg: c.danger, bg: c.dangerSoft),
    Tone.info => (fg: c.info, bg: c.infoSoft),
    Tone.neutral => (fg: s.onSurfaceVariant, bg: c.mutedSoft),
  };
}

/// The standard panel. Frosted glass over the aurora, or (with a [gradient]) a solid colourful card.
/// Tappable when [onTap] is set.
class AppCard extends StatelessWidget {
  const AppCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(Sp.x5),
      this.onTap,
      this.gradient,
      this.shadow = Elev.sm});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    if (gradient == null) {
      return GlassCard(padding: padding, onTap: onTap, child: child);
    }
    final radius = BorderRadius.circular(Rad.x2l);
    return DecoratedBox(
      decoration: BoxDecoration(
          borderRadius: radius, boxShadow: shadow, gradient: gradient),
      child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(padding: padding, child: child))),
    );
  }
}

/// A small coloured pill, like a Material UI `Chip` (size small, tonal).
class StatusChip extends StatelessWidget {
  const StatusChip(this.label,
      {super.key, this.tone = Tone.neutral, this.icon});

  final String label;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = toneColors(context, tone);
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: Sp.x2 + 2, vertical: Sp.x1),
      decoration:
          BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: c.fg),
          const SizedBox(width: Sp.x1)
        ],
        Text(label, style: context.text.labelMedium?.copyWith(color: c.fg)),
      ]),
    );
  }
}

/// A round tinted icon, used in lists (arrow up for money out, arrow down for money in).
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon,
      {super.key, this.tone = Tone.info, this.size = 40});

  final IconData icon;
  final Tone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = toneColors(context, tone);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.bg, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.5, color: c.fg),
    );
  }
}

/// Grey placeholder blocks that pulse while content loads (Material UI `Skeleton`).
class Skeleton extends StatefulWidget {
  const Skeleton(
      {super.key, this.width, this.height = 16, this.radius = Rad.md});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = context.semantic.mutedSoft;
    final peak = context.scheme.outlineVariant;
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
            color: Color.lerp(base, peak, _controller.value),
            borderRadius: BorderRadius.circular(widget.radius)),
      ),
    );
  }
}

/// What shows in place of the account cards while they load.
class AccountsSkeleton extends StatelessWidget {
  const AccountsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < 2; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: Sp.x4),
            child: AppCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 120, height: 14),
                    SizedBox(height: Sp.x3),
                    Skeleton(width: 200, height: 32, radius: Rad.lg),
                    SizedBox(height: Sp.x4),
                    Skeleton(width: 90, height: 12),
                  ]),
            ),
          ),
      ]);
}

/// A friendly "nothing here yet" panel with an optional button.
class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.message,
      this.action});

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding:
            const EdgeInsets.symmetric(vertical: Sp.x12, horizontal: Sp.x6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconBadge(icon, tone: Tone.neutral, size: 64),
          const SizedBox(height: Sp.x4),
          Text(title,
              style: context.text.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: Sp.x1),
          Text(message,
              style: context.text.bodyMedium
                  ?.copyWith(color: context.scheme.onSurfaceVariant),
              textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: Sp.x5), action!],
        ]),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Sp.x4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: context.text.titleLarge),
              if (subtitle != null)
                Text(subtitle!,
                    style: context.text.bodyMedium
                        ?.copyWith(color: context.scheme.onSurfaceVariant)),
            ]),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

/// A banner for something the person should know (a frozen account) or an error.
class Notice extends StatelessWidget {
  const Notice(this.message, {super.key, this.tone = Tone.danger, this.icon});

  final String message;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = toneColors(context, tone);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Sp.x3 + 2),
      decoration: BoxDecoration(
          color: c.bg, borderRadius: BorderRadius.circular(Rad.lg)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(
            icon ??
                (tone == Tone.danger
                    ? Icons.error_outline
                    : Icons.info_outline),
            size: 20,
            color: c.fg),
        const SizedBox(width: Sp.x3),
        Expanded(
            child: Text(message,
                style: context.text.bodyMedium?.copyWith(color: c.fg))),
      ]),
    );
  }
}

/// A label and a value on one line, for receipts and settings.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Sp.x2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 112, child: Text(label, style: context.text.bodySmall)),
          Expanded(
              child: Text(value,
                  style: context.text.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w500))),
        ]),
      );
}

/// The brand mark: a rounded square with the bank icon.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.28),
          gradient: Aurora.signature,
          boxShadow: const [
            BoxShadow(
                color: Color(0x667C3AED),
                blurRadius: 14,
                offset: Offset(0, 6),
                spreadRadius: -4)
          ],
        ),
        child:
            Icon(Icons.account_balance, size: size * 0.55, color: Colors.white),
      );
}

/// First letter of an email in a coloured circle.
class AvatarInitial extends StatelessWidget {
  const AvatarInitial(this.email, {super.key, this.radius = 18});

  final String? email;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final letter =
        (email == null || email!.isEmpty) ? '?' : email![0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: context.scheme.primaryContainer,
      child: Text(letter,
          style: context.text.labelLarge
              ?.copyWith(color: context.scheme.onPrimaryContainer)),
    );
  }
}

/// A card colour per currency, so accounts are recognisable at a glance. Every pairing keeps white text readable.
LinearGradient accountGradient(String currency) {
  final colors = switch (currency) {
    'INR' => [Tw.indigo600, Tw.violet600],
    'USD' => [Tw.emerald700, Tw.emerald900],
    'EUR' => [Tw.indigo800, Tw.slate900],
    'GBP' => [Tw.violet600, Tw.indigo900],
    _ => [Tw.slate700, Tw.slate900],
  };
  return LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors);
}
