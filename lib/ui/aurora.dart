/// The pieces that make this app look like itself: an aurora background, frosted glass, numbers that count up,
/// a live sparkline and money-flow bars, a bank-card face for each account, and a floating pill navigation.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../api/money.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

bool _reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// The base colour and the three glows behind every screen. Static (no endless animation), so it costs no battery.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? Aurora.night : Tw.slate50;
    // Light mode glows are paler so text stays readable on top of them.
    final a = dark ? 1.0 : 0.55;
    Widget blob(Color color, double size, double opacity) => IgnorePointer(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [color.withValues(alpha: opacity * a), color.withValues(alpha: 0)])),
          ),
        );
    return ColoredBox(
      color: base,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth.isFinite ? box.maxWidth : 800.0;
          final h = box.maxHeight.isFinite ? box.maxHeight : 800.0;
          final unit = math.max(w, h * 0.6);
          return Stack(children: [
            Positioned(left: -unit * 0.25, top: -unit * 0.30, child: blob(Aurora.tealDeep, unit * 0.9, 0.34)),
            Positioned(right: -unit * 0.30, top: h * 0.12, child: blob(Aurora.violet, unit * 0.95, 0.30)),
            Positioned(left: w * 0.10, bottom: -unit * 0.40, child: blob(Aurora.fuchsia, unit * 0.85, 0.16)),
            Positioned.fill(child: child),
          ]);
        },
      ),
    );
  }
}

/// A scaffold sitting on the aurora (transparent app bar, no page colour of its own).
class AuroraScaffold extends StatelessWidget {
  const AuroraScaffold({super.key, this.appBar, required this.body, this.bottomNavigationBar, this.extendBody = false});

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final bool extendBody;

  @override
  Widget build(BuildContext context) => AuroraBackground(
        child: Scaffold(backgroundColor: Colors.transparent, appBar: appBar, body: body, bottomNavigationBar: bottomNavigationBar, extendBody: extendBody),
      );
}

/// Frosted glass: a blurred, translucent panel with a bright hairline edge, like the surface of a lit window.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(Sp.x5), this.radius = Rad.x2l, this.onTap, this.blur = 18});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final r = BorderRadius.circular(radius);
    final fill = dark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.72);
    final edge = dark ? Colors.white.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.9);
    final shadowEdge = dark ? Colors.transparent : Tw.slate200.withValues(alpha: 0.9);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: dark ? const [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 12), spreadRadius: -12)] : const [BoxShadow(color: Color(0x140F172A), blurRadius: 24, offset: Offset(0, 8), spreadRadius: -8)],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: r,
              color: fill,
              border: Border.all(color: dark ? edge : shadowEdge),
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white.withValues(alpha: dark ? 0.07 : 0.35), Colors.white.withValues(alpha: 0)]),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(borderRadius: r, onTap: onTap, child: Padding(padding: padding, child: child)),
            ),
          ),
        ),
      ),
    );
  }
}

/// A balance that counts up to its value, then counts smoothly to each new value. (Skipped if the device asks
/// for reduced motion.)
class CountUpText extends StatelessWidget {
  const CountUpText({super.key, required this.minor, required this.digits, this.currency, this.showCurrency = true, this.style});

  final int minor;
  final int digits;
  final String? currency;
  final bool showCurrency;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: _reduceMotion(context) ? minor.toDouble() : 0, end: minor.toDouble()),
      duration: _reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(formatMinor(v.round(), digits, currency: currency, showCurrency: showCurrency), style: style),
    );
  }
}

/// A smooth balance line with a glowing end point.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, this.height = 72, this.color = Aurora.teal});

  final List<double> values;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _SparkPainter(values, color)));
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = values.length < 2 ? <double>[values.isEmpty ? 0 : values.first, values.isEmpty ? 0 : values.first] : values;
    final lo = pts.reduce(math.min);
    final hi = pts.reduce(math.max);
    final span = (hi - lo).abs() < 1e-9 ? 1.0 : hi - lo;
    const pad = 6.0;
    Offset at(int i) => Offset(pad + (size.width - 2 * pad) * i / (pts.length - 1), size.height - pad - (size.height - 2 * pad) * ((pts[i] - lo) / span));

    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < pts.length; i++) {
      final p0 = at(i - 1);
      final p1 = at(i);
      final mid = (p0.dx + p1.dx) / 2;
      path.cubicTo(mid, p0.dy, mid, p1.dy, p1.dx, p1.dy); // a smooth S between points, never overshooting
    }
    final fill = Path.from(path)..lineTo(at(pts.length - 1).dx, size.height)..lineTo(at(0).dx, size.height)..close();
    canvas.drawPath(fill, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [color.withValues(alpha: 0.35), color.withValues(alpha: 0)]));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(Offset.zero, Offset(size.width, 0), [Aurora.teal, Aurora.violet, Aurora.fuchsia], [0.0, 0.5, 1.0]),
    );
    final end = at(pts.length - 1);
    canvas.drawCircle(end, 9, Paint()..color = color.withValues(alpha: 0.25));
    canvas.drawCircle(end, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.values != values || old.color != color;
}

/// Seven small bars, money in beside money out, one pair per day.
class FlowBars extends StatelessWidget {
  const FlowBars({super.key, required this.incoming, required this.outgoing, required this.labels, this.height = 96});

  final List<double> incoming;
  final List<double> outgoing;
  final List<String> labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    final muted = context.scheme.onSurfaceVariant;
    return Column(children: [
      SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _BarsPainter(incoming, outgoing, context.scheme.outlineVariant))),
      const SizedBox(height: Sp.x2),
      Row(children: [for (final l in labels) Expanded(child: Text(l, textAlign: TextAlign.center, style: context.text.labelSmall?.copyWith(color: muted)))]),
    ]);
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.incoming, this.outgoing, this.grid);

  final List<double> incoming;
  final List<double> outgoing;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final n = incoming.length;
    final top = [...incoming, ...outgoing].fold<double>(0, math.max);
    canvas.drawLine(Offset(0, size.height - 0.5), Offset(size.width, size.height - 0.5), Paint()..color = grid);
    if (n == 0) return;
    final slot = size.width / n;
    final barW = math.min(10.0, slot / 3.2);
    void bar(double x, double value, Color color) {
      final h = top <= 0 ? 0.0 : math.max(value <= 0 ? 0.0 : 3.0, (size.height - 6) * value / top);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, size.height - h, barW, h), const Radius.circular(4)), Paint()..color = color);
    }

    for (var i = 0; i < n; i++) {
      final cx = slot * i + slot / 2;
      bar(cx - barW - 1.5, incoming[i], Aurora.moneyIn);
      bar(cx + 1.5, outgoing[i], Aurora.moneyOut);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.incoming != incoming || old.outgoing != outgoing;
}

/// The face of an account, drawn like a bank card: a glossy gradient, a chip, soft arcs and a masked number.
class AccountCardFace extends StatelessWidget {
  const AccountCardFace({super.key, required this.gradient, required this.child, this.onTap, this.radius = 26});

  final Gradient gradient;
  final Widget child;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 32, offset: Offset(0, 16), spreadRadius: -10)]),
      child: ClipRRect(
        borderRadius: r,
        child: Stack(children: [
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: gradient))),
          Positioned.fill(child: CustomPaint(painter: _CardArtPainter())),
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: r, border: Border.all(color: Colors.white.withValues(alpha: 0.22))))),
          Material(type: MaterialType.transparency, child: InkWell(borderRadius: r, onTap: onTap, child: Padding(padding: const EdgeInsets.all(Sp.x5), child: child))),
        ]),
      ),
    );
  }
}

class _CardArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.10);
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(Offset(size.width * 1.02, size.height * -0.1), size.height * (0.45 + i * 0.16), ring);
    }
    canvas.drawCircle(Offset(size.width * 0.05, size.height * 1.15), size.height * 0.55, Paint()..color = Colors.white.withValues(alpha: 0.06));
    final sheen = Paint()..shader = ui.Gradient.linear(Offset(size.width * 0.2, 0), Offset(size.width * 0.8, size.height), [Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0)]);
    canvas.drawPath(Path()..moveTo(0, 0)..lineTo(size.width * 0.55, 0)..lineTo(size.width * 0.15, size.height)..lineTo(0, size.height)..close(), sheen);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// The little gold-style chip on a bank card.
class CardChip extends StatelessWidget {
  const CardChip({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFDE68A), Color(0xFFD97706)]),
        ),
        child: CustomPaint(painter: _ChipLines()),
      );
}

class _ChipLines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0x66000000);
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), p);
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), p);
    canvas.drawLine(Offset(size.width * 2 / 3, 0), Offset(size.width * 2 / 3, size.height), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// A round glass button with a label under it (the quick actions on Home).
class OrbAction extends StatelessWidget {
  const OrbAction({super.key, required this.icon, required this.label, required this.onTap, this.highlight = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 44,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: highlight ? Aurora.signature : null,
              color: highlight ? null : (dark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.85)),
              border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.14) : Tw.slate200),
              boxShadow: highlight ? const [BoxShadow(color: Color(0x557C3AED), blurRadius: 18, offset: Offset(0, 8))] : null,
            ),
            child: Icon(icon, color: highlight ? Colors.white : context.scheme.onSurface),
          ),
          const SizedBox(height: Sp.x2),
          Text(label, style: context.text.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

/// One entry of the floating navigation.
class NavEntry {
  const NavEntry(this.id, this.label, this.icon, this.selectedIcon);

  final String id;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The phone navigation: a floating glass pill. The selected item glows with the aurora gradient.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({super.key, required this.entries, required this.index, required this.onSelect});

  final List<NavEntry> entries;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x3),
      child: Container(
        key: const Key('floating-nav'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 28, offset: Offset(0, 12), spreadRadius: -8)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: dark ? Colors.white.withValues(alpha: 0.10) : Colors.white.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.16) : Tw.slate200),
              ),
              child: Row(children: [
                for (var i = 0; i < entries.length; i++)
                  Expanded(
                    child: _NavItem(entry: entries[i], selected: i == index, onTap: () => onSelect(i)),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.entry, required this.selected, required this.onTap});

  final NavEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : context.scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: entry.label,
      child: GestureDetector(
        key: Key('nav-${entry.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: _reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: Sp.x2 + 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: selected ? Aurora.signature : null,
            boxShadow: selected ? const [BoxShadow(color: Color(0x667C3AED), blurRadius: 16, offset: Offset(0, 6), spreadRadius: -4)] : null,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(selected ? entry.selectedIcon : entry.icon, color: fg, size: 22),
            const SizedBox(height: 2),
            Text(entry.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.labelSmall?.copyWith(color: fg, fontSize: 11)),
          ]),
        ),
      ),
    );
  }
}

/// The wide-screen navigation: a slim glass rail with the logo on top and the person at the bottom.
class SideRail extends StatelessWidget {
  const SideRail({super.key, required this.entries, required this.index, required this.onSelect, required this.top, required this.bottom});

  final List<NavEntry> entries;
  final int index;
  final ValueChanged<int> onSelect;
  final Widget top;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(Sp.x3),
      child: GlassCard(
        key: const Key('side-rail'),
        radius: 28,
        padding: const EdgeInsets.symmetric(vertical: Sp.x4, horizontal: Sp.x2),
        child: SizedBox(
          width: 64,
          child: Column(children: [
            top,
            const SizedBox(height: Sp.x6),
            for (var i = 0; i < entries.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Tooltip(
                  message: entries[i].label,
                  preferBelow: false,
                  child: GestureDetector(
                    key: Key('nav-${entries[i].id}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: i == index ? Aurora.signature : null,
                        color: i == index ? null : Colors.transparent,
                        border: i == index ? null : Border.all(color: Colors.transparent),
                        boxShadow: i == index ? const [BoxShadow(color: Color(0x667C3AED), blurRadius: 16, offset: Offset(0, 6), spreadRadius: -4)] : null,
                      ),
                      child: Icon(i == index ? entries[i].selectedIcon : entries[i].icon, color: i == index ? Colors.white : (dark ? Tw.slate300 : Tw.slate600)),
                    ),
                  ),
                ),
              ),
            const Spacer(),
            bottom,
          ]),
        ),
      ),
    );
  }
}
