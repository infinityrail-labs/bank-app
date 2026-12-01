/// The floating pill bar (phones) and the icon rail (wide screens).
library;

import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import 'backdrop.dart';
import 'motion.dart';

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
  const FloatingNavBar(
      {super.key,
      required this.entries,
      required this.index,
      required this.onSelect});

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
          boxShadow: const [
            BoxShadow(
                color: Color(0x59000000),
                blurRadius: 28,
                offset: Offset(0, 12),
                spreadRadius: -8)
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: dark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.white.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                    color: dark
                        ? Colors.white.withValues(alpha: 0.16)
                        : Tw.slate200),
              ),
              child: Row(children: [
                for (var i = 0; i < entries.length; i++)
                  Expanded(
                    child: _NavItem(
                        entry: entries[i],
                        selected: i == index,
                        onTap: () => onSelect(i)),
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
  const _NavItem(
      {required this.entry, required this.selected, required this.onTap});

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
          duration: reduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: Sp.x2 + 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: selected ? Aurora.signature : null,
            boxShadow: selected
                ? const [
                    BoxShadow(
                        color: Color(0x667C3AED),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                        spreadRadius: -4)
                  ]
                : null,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(selected ? entry.selectedIcon : entry.icon,
                color: fg, size: 22),
            const SizedBox(height: 2),
            Text(entry.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    context.text.labelSmall?.copyWith(color: fg, fontSize: 11)),
          ]),
        ),
      ),
    );
  }
}

/// The wide-screen navigation: a slim glass rail with the logo on top and the person at the bottom.
class SideRail extends StatelessWidget {
  const SideRail(
      {super.key,
      required this.entries,
      required this.index,
      required this.onSelect,
      required this.top,
      required this.bottom});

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
                        border: i == index
                            ? null
                            : Border.all(color: Colors.transparent),
                        boxShadow: i == index
                            ? const [
                                BoxShadow(
                                    color: Color(0x667C3AED),
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                    spreadRadius: -4)
                              ]
                            : null,
                      ),
                      child: Icon(
                          i == index
                              ? entries[i].selectedIcon
                              : entries[i].icon,
                          color: i == index
                              ? Colors.white
                              : (dark ? Tw.slate300 : Tw.slate600)),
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
