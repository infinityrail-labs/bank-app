// The Ctrl+K "jump to anything" box.

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'aurora.dart';

class PaletteAction {
  const PaletteAction(this.title, this.icon, this.run, {this.hint});

  final String title;
  final IconData icon;
  final VoidCallback run;
  final String? hint;
}

/// A "jump to anything" box, opened with Ctrl+K (Cmd+K on a Mac) or the search pill. Type to filter,
/// Enter runs the first match.
Future<void> showCommandPalette(
    BuildContext context, List<PaletteAction> actions) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (context) => _Palette(actions: actions),
  );
}

class _Palette extends StatefulWidget {
  const _Palette({required this.actions});

  final List<PaletteAction> actions;

  @override
  State<_Palette> createState() => _PaletteState();
}

class _PaletteState extends State<_Palette> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<PaletteAction> get _matches {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return widget.actions;
    return widget.actions
        .where((a) => a.title.toLowerCase().contains(q))
        .toList();
  }

  void _run(PaletteAction a) {
    Navigator.of(context).pop();
    a.run();
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(Sp.x4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: GlassCard(
          key: const Key('command-palette'),
          padding: EdgeInsets.zero,
          blur: 28,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.all(Sp.x3),
              child: TextField(
                controller: _query,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (matches.isNotEmpty) _run(matches.first);
                },
                decoration: const InputDecoration(
                    hintText: 'Type a command…',
                    prefixIcon: Icon(Icons.search)),
              ),
            ),
            const Divider(),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 340),
              child: matches.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(Sp.x6),
                      child: Text('Nothing matches “${_query.text}”.',
                          style: context.text.bodyMedium))
                  : ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(Sp.x2),
                      children: [
                        for (final a in matches)
                          ListTile(
                            leading: Icon(a.icon),
                            title: Text(a.title),
                            trailing: a.hint == null
                                ? null
                                : Text(a.hint!, style: context.text.bodySmall),
                            onTap: () => _run(a),
                          ),
                      ],
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
