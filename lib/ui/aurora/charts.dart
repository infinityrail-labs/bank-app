/// Number count-up, the balance line, and the weekly in/out bars.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../api/money.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import 'motion.dart';

/// A balance that counts up to its value, then counts smoothly to each new value. (Skipped if the device asks
/// for reduced motion.)
class CountUpText extends StatelessWidget {
  const CountUpText(
      {super.key,
      required this.minor,
      required this.digits,
      this.currency,
      this.showCurrency = true,
      this.style});

  final int minor;
  final int digits;
  final String? currency;
  final bool showCurrency;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
          begin: reduceMotion(context) ? minor.toDouble() : 0,
          end: minor.toDouble()),
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(
          formatMinor(v.round(), digits,
              currency: currency, showCurrency: showCurrency),
          style: style),
    );
  }
}

/// A smooth balance line with a glowing end point.
class Sparkline extends StatelessWidget {
  const Sparkline(
      {super.key,
      required this.values,
      this.height = 72,
      this.color = Aurora.teal});

  final List<double> values;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _SparkPainter(values, color)));
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = values.length < 2
        ? <double>[
            values.isEmpty ? 0 : values.first,
            values.isEmpty ? 0 : values.first
          ]
        : values;
    final lo = pts.reduce(math.min);
    final hi = pts.reduce(math.max);
    final span = (hi - lo).abs() < 1e-9 ? 1.0 : hi - lo;
    const pad = 6.0;
    Offset at(int i) => Offset(
        pad + (size.width - 2 * pad) * i / (pts.length - 1),
        size.height - pad - (size.height - 2 * pad) * ((pts[i] - lo) / span));

    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < pts.length; i++) {
      final p0 = at(i - 1);
      final p1 = at(i);
      final mid = (p0.dx + p1.dx) / 2;
      path.cubicTo(mid, p0.dy, mid, p1.dy, p1.dx,
          p1.dy); // a smooth S between points, never overshooting
    }
    final fill = Path.from(path)
      ..lineTo(at(pts.length - 1).dx, size.height)
      ..lineTo(at(0).dx, size.height)
      ..close();
    canvas.drawPath(
        fill,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height),
              [color.withValues(alpha: 0.35), color.withValues(alpha: 0)]));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(Offset.zero, Offset(size.width, 0),
            [Aurora.teal, Aurora.violet, Aurora.fuchsia], [0.0, 0.5, 1.0]),
    );
    final end = at(pts.length - 1);
    canvas.drawCircle(end, 9, Paint()..color = color.withValues(alpha: 0.25));
    canvas.drawCircle(end, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.values != values || old.color != color;
}

/// Seven small bars, money in beside money out, one pair per day.
class FlowBars extends StatelessWidget {
  const FlowBars(
      {super.key,
      required this.incoming,
      required this.outgoing,
      required this.labels,
      this.height = 96});

  final List<double> incoming;
  final List<double> outgoing;
  final List<String> labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    final muted = context.scheme.onSurfaceVariant;
    return Column(children: [
      SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
              painter: _BarsPainter(
                  incoming, outgoing, context.scheme.outlineVariant))),
      const SizedBox(height: Sp.x2),
      Row(children: [
        for (final l in labels)
          Expanded(
              child: Text(l,
                  textAlign: TextAlign.center,
                  style: context.text.labelSmall?.copyWith(color: muted)))
      ]),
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
    canvas.drawLine(Offset(0, size.height - 0.5),
        Offset(size.width, size.height - 0.5), Paint()..color = grid);
    if (n == 0) return;
    final slot = size.width / n;
    final barW = math.min(10.0, slot / 3.2);
    void bar(double x, double value, Color color) {
      final h = top <= 0
          ? 0.0
          : math.max(value <= 0 ? 0.0 : 3.0, (size.height - 6) * value / top);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, size.height - h, barW, h),
              const Radius.circular(4)),
          Paint()..color = color);
    }

    for (var i = 0; i < n; i++) {
      final cx = slot * i + slot / 2;
      bar(cx - barW - 1.5, incoming[i], Aurora.moneyIn);
      bar(cx + 1.5, outgoing[i], Aurora.moneyOut);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.incoming != incoming || old.outgoing != outgoing;
}
