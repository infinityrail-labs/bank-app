/// Bank-card faces and the round quick-action buttons.
library;

import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';

/// The face of an account, drawn like a bank card: a glossy gradient, a chip, soft arcs and a masked number.
class AccountCardFace extends StatelessWidget {
  const AccountCardFace(
      {super.key,
      required this.gradient,
      required this.child,
      this.onTap,
      this.radius = 26});

  final Gradient gradient;
  final Widget child;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: const [
        BoxShadow(
            color: Color(0x40000000),
            blurRadius: 32,
            offset: Offset(0, 16),
            spreadRadius: -10)
      ]),
      child: ClipRRect(
        borderRadius: r,
        child: Stack(children: [
          Positioned.fill(
              child:
                  DecoratedBox(decoration: BoxDecoration(gradient: gradient))),
          Positioned.fill(child: CustomPaint(painter: _CardArtPainter())),
          Positioned.fill(
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      borderRadius: r,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22))))),
          Material(
              type: MaterialType.transparency,
              child: InkWell(
                  borderRadius: r,
                  onTap: onTap,
                  child: Padding(
                      padding: const EdgeInsets.all(Sp.x5), child: child))),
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
      canvas.drawCircle(Offset(size.width * 1.02, size.height * -0.1),
          size.height * (0.45 + i * 0.16), ring);
    }
    canvas.drawCircle(
        Offset(size.width * 0.05, size.height * 1.15),
        size.height * 0.55,
        Paint()..color = Colors.white.withValues(alpha: 0.06));
    final sheen = Paint()
      ..shader = ui.Gradient.linear(
          Offset(size.width * 0.2, 0), Offset(size.width * 0.8, size.height), [
        Colors.white.withValues(alpha: 0.18),
        Colors.white.withValues(alpha: 0)
      ]);
    canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(size.width * 0.55, 0)
          ..lineTo(size.width * 0.15, size.height)
          ..lineTo(0, size.height)
          ..close(),
        sheen);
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
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFDE68A), Color(0xFFD97706)]),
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
    canvas.drawLine(
        Offset(0, size.height / 2), Offset(size.width, size.height / 2), p);
    canvas.drawLine(
        Offset(size.width / 3, 0), Offset(size.width / 3, size.height), p);
    canvas.drawLine(Offset(size.width * 2 / 3, 0),
        Offset(size.width * 2 / 3, size.height), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// A round glass button with a label under it (the quick actions on Home).
class OrbAction extends StatelessWidget {
  const OrbAction(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap,
      this.highlight = false});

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
              color: highlight
                  ? null
                  : (dark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.white.withValues(alpha: 0.85)),
              border: Border.all(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.14)
                      : Tw.slate200),
              boxShadow: highlight
                  ? const [
                      BoxShadow(
                          color: Color(0x557C3AED),
                          blurRadius: 18,
                          offset: Offset(0, 8))
                    ]
                  : null,
            ),
            child: Icon(icon,
                color: highlight ? Colors.white : context.scheme.onSurface),
          ),
          const SizedBox(height: Sp.x2),
          Text(label,
              style: context.text.labelMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}
