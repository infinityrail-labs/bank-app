/// The aurora backdrop, the scaffold that wears it, and frosted glass.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../theme/tokens.dart';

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
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  color.withValues(alpha: opacity * a),
                  color.withValues(alpha: 0)
                ])),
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
            Positioned(
                left: -unit * 0.25,
                top: -unit * 0.30,
                child: blob(Aurora.tealDeep, unit * 0.9, 0.34)),
            Positioned(
                right: -unit * 0.30,
                top: h * 0.12,
                child: blob(Aurora.violet, unit * 0.95, 0.30)),
            Positioned(
                left: w * 0.10,
                bottom: -unit * 0.40,
                child: blob(Aurora.fuchsia, unit * 0.85, 0.16)),
            Positioned.fill(child: child),
          ]);
        },
      ),
    );
  }
}

/// A scaffold sitting on the aurora (transparent app bar, no page colour of its own).
class AuroraScaffold extends StatelessWidget {
  const AuroraScaffold(
      {super.key,
      this.appBar,
      required this.body,
      this.bottomNavigationBar,
      this.extendBody = false});

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final bool extendBody;

  @override
  Widget build(BuildContext context) => AuroraBackground(
        child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: appBar,
            body: body,
            bottomNavigationBar: bottomNavigationBar,
            extendBody: extendBody),
      );
}

/// Frosted glass: a blurred, translucent panel with a bright hairline edge, like the surface of a lit window.
class GlassCard extends StatelessWidget {
  const GlassCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(Sp.x5),
      this.radius = Rad.x2l,
      this.onTap,
      this.blur = 18});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final r = BorderRadius.circular(radius);
    final fill = dark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.72);
    final edge = dark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.white.withValues(alpha: 0.9);
    final shadowEdge =
        dark ? Colors.transparent : Tw.slate200.withValues(alpha: 0.9);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: dark
            ? const [
                BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 30,
                    offset: Offset(0, 12),
                    spreadRadius: -12)
              ]
            : const [
                BoxShadow(
                    color: Color(0x140F172A),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                    spreadRadius: -8)
              ],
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
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: dark ? 0.07 : 0.35),
                    Colors.white.withValues(alpha: 0)
                  ]),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                  borderRadius: r,
                  onTap: onTap,
                  child: Padding(padding: padding, child: child)),
            ),
          ),
        ),
      ),
    );
  }
}
