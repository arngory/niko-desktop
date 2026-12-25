import 'dart:async';

import 'package:flutter/widgets.dart';

import '../daemon/daemon.dart';
import '../l10n/strings.dart';
import '../theme/niko_theme.dart';
import '../ui/controls.dart';
import '../ui/dialog.dart';
import '../ui/fields.dart';
import 'nodes_screen.dart' show groupName;

/// A profile picked from all of them, by their groups: the one a rule, a chain or a group goes through.
class ProfilePicker extends StatefulWidget {
  const ProfilePicker({
    super.key,
    required this.read,
    required this.strings,
    required this.onClose,
    required this.onPick,
    this.title,
    this.offers,
    this.onNone,
  });

  final Future<List<(GroupRow, List<ProfileRow>)>> Function() read;
  final NikoStrings strings;

  /// Null: a rule's.
  final String? title;

  /// Whether a profile can be picked here; null: every one.
  final bool Function(ProfileRow)? offers;

  /// Picks none, a row above the profiles; null: one is to be picked.
  final VoidCallback? onNone;
  final VoidCallback onClose;
  final ValueChanged<ProfileRow> onPick;

  @override
  State<ProfilePicker> createState() => _ProfilePickerState();
}

class _ProfilePickerState extends State<ProfilePicker> {
  List<(GroupRow, List<ProfileRow>)>? _groups;
  String _error = '';
  String _query = '';

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    try {
      final groups = await widget.read();
      if (mounted) setState(() => _groups = groups);
    } catch (e) {
      if (mounted) setState(() => _error = daemonError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = widget.strings;
    final query = _query.trim().toLowerCase();
    // a heading or a profile a row, built as they are scrolled to: there may be thousands
    final rows = <Object>[
      for (final (group, profiles) in _groups ?? const <(GroupRow, List<ProfileRow>)>[])
        if (profiles
                .where((p) => widget.offers?.call(p) ?? true)
                .where((p) => query.isEmpty || p.name.toLowerCase().contains(query) || p.address.toLowerCase().contains(query))
                .toList()
            case final shown when shown.isNotEmpty) ...[groupName(group, strings), ...shown],
    ];
    return NikoDialog(
      title: widget.title ?? strings.rulePickExit,
      cancelLabel: strings.ruleCancel,
      onClose: widget.onClose,
      errorTitle: strings.rulePickUnread,
      error: _error,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          NikoSearchField(label: strings.profilesSearch, onChanged: (text) => setState(() => _query = text)),
          const SizedBox(height: NikoSpace.s3),
          if (widget.onNone case final none?) NikoLinkRow(title: strings.pickNone, onPressed: none),
          if (_groups != null && rows.isEmpty) Text(strings.rulePickNone, style: NikoType.body.style(colors.ink2)),
          if (rows.isNotEmpty)
            SizedBox(
              height: 320,
              child: ListView.builder(
                itemCount: rows.length,
                itemBuilder: (context, i) => switch (rows[i]) {
                  final ProfileRow p => NikoLinkRow(
                      title: p.name.isEmpty ? p.address : p.name,
                      sub: p.name.isEmpty ? null : p.address,
                      divider: rows[i - 1] is ProfileRow,
                      onPressed: () => widget.onPick(p),
                    ),
                  final heading => Padding(
                      padding: const EdgeInsets.fromLTRB(NikoSpace.s4, NikoSpace.s3, NikoSpace.s4, NikoSpace.s1),
                      child: Semantics(
                        header: true,
                        child: Text('$heading', style: NikoType.bodySm.style(colors.ink2)),
                      ),
                    ),
                },
              ),
            ),
        ],
      ),
    );
  }
}
