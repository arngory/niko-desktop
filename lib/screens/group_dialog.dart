import 'dart:async';

import 'package:flutter/widgets.dart';

import '../daemon/daemon.dart';
import '../l10n/strings.dart';
import '../state/profiles_feed.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/controls.dart';
import '../ui/dialog.dart';
import '../ui/fields.dart';
import '../ui/icons.dart';
import '../ui/list.dart';
import 'profile_picker.dart';

/// A group of the user's, new or stored: its name; a subscription's address and how it is updated (D-SUB-02, D-SUB-08);
/// how its profile is chosen, by hand or the quickest, which is all the default group and a node's have here; the
/// profiles all of it goes through; its deletion after a word of how many profiles go with it.
class GroupDialog extends StatefulWidget {
  const GroupDialog({super.key, required this.feed, required this.group, required this.strings});

  final ProfilesFeed feed;

  /// Id 0: a new one.
  final GroupRow group;
  final NikoStrings strings;

  @override
  State<GroupDialog> createState() => _GroupDialogState();
}

class _GroupDialogState extends State<GroupDialog> {
  /// A subscription's timed update where none was set: once a day, as the daemon has it.
  static const _day = 1440;

  late final _info = widget.group.info ?? const SubscriptionInfo();
  late String _name = widget.group.name;
  late String _link = _info.link;
  late String _agent = _info.customUserAgent;
  late String _minutes = '${_info.autoUpdateDelay > 0 ? _info.autoUpdateDelay : _day}';
  late bool _auto = _info.autoUpdate;
  late bool _connectedOnly = _info.updateWhenConnectedOnly;
  late bool _oneOfEach = _info.deduplication;
  late bool _resolve = _info.forceResolve;
  late bool _best = widget.group.autoSelect ?? false;
  late final _own = widget.feed.ownSettings(widget.group);
  late int _front = widget.group.frontProxy ?? 0;
  late int _landing = widget.group.landingProxy ?? 0;

  /// The names of the profiles by their ids, for the two above; null: not read yet.
  Map<int, String>? _names;

  /// A profile is picked: the one before the group's servers (true), or after them; null: none is.
  bool? _picking;
  bool _confirming = false;
  bool _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    if (widget.feed.chains && (_front != 0 || _landing != 0)) unawaited(_readNames());
  }

  Future<void> _readNames() async {
    try {
      final groups = await widget.feed.pickable();
      if (!mounted) return;
      setState(() => _names = {for (final (_, rows) in groups) for (final p in rows) p.id: _nameOf(p)});
    } catch (_) {
      // the ids go without their names; a save leaves them as they are
    }
  }

  static String _nameOf(ProfileRow p) => p.name.isEmpty ? p.address : p.name;

  Widget _hopRow(String title, String sub, int id, {required bool front, bool divider = false}) => NikoLinkRow(
    title: title,
    sub: sub,
    value: id == 0
        ? widget.strings.pickNone
        : _names == null
            ? ''
            : _names![id] ?? widget.strings.pickGone,
    divider: divider,
    lines: 2,
    onPressed: () => setState(() => _picking = front),
  );

  void _picked(int id, [String name = '']) => setState(() {
    if (id != 0) _names = {...?_names, id: name};
    _picking! ? _front = id : _landing = id;
    _picking = null;
  });

  Future<void> _run(Future<String> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    // done: the feed closes the dialog
    final error = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  void _save() {
    final group = widget.group;
    final name = _name.trim();
    // a subscription may have no name: the daemon gives it one, and its first update the provider's
    if (_own && name.isEmpty && !group.subscription) return setState(() => _error = widget.strings.groupNameNeeded);
    final minutes = int.tryParse(_minutes.trim()) ?? 0;
    if (group.subscription && _auto && minutes < 15) return setState(() => _error = widget.strings.groupMinutesNeeded);
    _run(
      () => widget.feed.saveGroup(
        GroupRow(
          id: group.id,
          name: name,
          subscription: group.subscription,
          autoSelect: widget.feed.choosesBest ? _best : null,
          frontProxy: widget.feed.chains ? _front : null,
          landingProxy: widget.feed.chains ? _landing : null,
          info: !group.subscription
              ? null
              : SubscriptionInfo(
                  link: _link.trim(),
                  customUserAgent: _agent.trim(),
                  autoUpdate: _auto,
                  autoUpdateDelay: _auto ? minutes : (_info.autoUpdateDelay > 0 ? _info.autoUpdateDelay : _day),
                  updateWhenConnectedOnly: _connectedOnly,
                  deduplication: _oneOfEach,
                  forceResolve: _resolve,
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final group = widget.group;
    const gap = SizedBox(height: NikoSpace.s4);
    final dialog = NikoDialog(
      title: group.id == 0 ? strings.groupNew : strings.groupSettings,
      cancelLabel: strings.cancel,
      saveLabel: strings.save,
      onClose: widget.feed.closeGroup,
      onSave: _busy ? null : _save,
      errorTitle: strings.groupNotSaved,
      error: _error,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_own) ...[
            NikoField(label: strings.groupName, value: _name, onChanged: (v) => _name = v, onSubmit: _save),
            gap,
          ],
          if (widget.feed.choosesBest) ...[
            NikoSwitchRow(
              title: strings.groupBest,
              sub: strings.groupBestSub,
              lines: 4,
              on: _best,
              onChanged: (v) => setState(() => _best = v),
            ),
            gap,
          ],
          if (widget.feed.chains) ...[
            NikoGroup(
              rows: [
                _hopRow(strings.groupFront, strings.groupFrontSub, _front, front: true),
                _hopRow(strings.groupLanding, strings.groupLandingSub, _landing, front: false, divider: true),
              ],
            ),
            gap,
          ],
          if (group.subscription) ...[
            NikoField(label: strings.groupLink, value: _link, mono: true, onChanged: (v) => _link = v, onSubmit: _save),
            gap,
            NikoSwitchRow(title: strings.groupAuto, on: _auto, onChanged: (v) => setState(() => _auto = v)),
            if (_auto) ...[
              const SizedBox(height: NikoSpace.s2),
              NikoField(
                label: strings.groupMinutes,
                value: _minutes,
                input: FieldInput.port,
                onChanged: (v) => _minutes = v,
                onSubmit: _save,
              ),
              const SizedBox(height: NikoSpace.s2),
              NikoSwitchRow(
                title: strings.groupConnectedOnly,
                on: _connectedOnly,
                onChanged: (v) => setState(() => _connectedOnly = v),
              ),
            ],
            NikoSwitchRow(
              title: strings.groupOneOfEach,
              sub: strings.groupOneOfEachSub,
              on: _oneOfEach,
              onChanged: (v) => setState(() => _oneOfEach = v),
            ),
            NikoSwitchRow(
              title: strings.groupResolve,
              sub: strings.groupResolveSub,
              on: _resolve,
              onChanged: (v) => setState(() => _resolve = v),
            ),
            const SizedBox(height: NikoSpace.s2),
            NikoField(label: strings.groupAgent, value: _agent, mono: true, onChanged: (v) => _agent = v, onSubmit: _save),
            gap,
          ],
          if (group.id != 0 && _own) ...[
            if (_confirming) ...[
              NikoBanner(icon: NikoIcons.trash, title: strings.groupDeleteConfirm(group.profiles), danger: true),
              const SizedBox(height: NikoSpace.s2),
            ],
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: NikoGhostButton(
                label: _confirming ? strings.groupDeleteSure : strings.groupDelete,
                onPressed: _busy
                    ? null
                    : _confirming
                        ? () => _run(() => widget.feed.deleteGroup(group.id))
                        : () => setState(() => _confirming = true),
              ),
            ),
            gap,
          ],
        ],
      ),
    );
    final picking = _picking;
    return Stack(
      children: [
        ExcludeSemantics(
          excluding: picking != null,
          child: ExcludeFocus(excluding: picking != null, child: dialog),
        ),
        if (picking != null)
          ProfilePicker(
            read: widget.feed.pickable,
            strings: strings,
            title: picking ? strings.groupFront : strings.groupLanding,
            // one server each, and not the same one twice
            offers: (p) => p.type != 'chain' && p.id != (picking ? _landing : _front),
            onNone: () => _picked(0),
            onClose: () => setState(() => _picking = null),
            onPick: (p) => _picked(p.id, _nameOf(p)),
          ),
      ],
    );
  }
}
