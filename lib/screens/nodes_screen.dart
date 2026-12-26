import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../daemon/daemon.dart';
import '../l10n/strings.dart';
import '../state/profiles_feed.dart';
import '../state/window_settings.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/controls.dart';
import '../ui/format.dart';
import '../ui/header.dart';
import '../ui/icons.dart';
import '../ui/pressable.dart';
import '../ui/snackbar.dart';
import 'group_dialog.dart';
import 'node_check_dialog.dart';
import 'node_lan_dialog.dart';
import 'node_rules.dart';
import 'share_dialog.dart';

/// Узлы (B-Profiles, D-MAIN-07): the groups beside the profiles of the one chosen; a profile pressed is the one the
/// window connects with; one is added from a link (+) and deleted, with a way back for a while. A subscription's
/// group says its traffic, expiry and last update, and updates on demand (D-SUB-01…03). A raycontrol node's group is
/// its card (D-NODE-01…07): its name, its owner's note, its traffic and term, when its subscription came and comes
/// next, that it is signed, its ways to connect (the group's profiles), its update, its removal. A profile opens in
/// the editor (D-PROFILE-01), but a node's, which its subscription writes; a group of the user's takes a new one.
class NodesScreen extends StatelessWidget {
  const NodesScreen({
    super.key,
    required this.feed,
    required this.linked,
    required this.onAdd,
    this.onEdit,
    this.onNew,
    this.onAdmin,
    this.settings,
  });

  final ProfilesFeed feed;

  /// Which notes of the nodes' new rules were read; null: none is shown.
  final WindowSettings? settings;

  /// The window talks to the daemon: without it the store cannot be read.
  final bool linked;
  final VoidCallback onAdd;

  /// Opens a profile in the editor; null: no editor.
  final ValueChanged<ProfileRow>? onEdit;

  /// Opens the editor for a new profile in the group shown; null: no editor.
  final VoidCallback? onNew;

  /// Opens the admin panel of a node this computer is an admin of; null: the service has none.
  final ValueChanged<NodeRow>? onAdmin;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = NikoStrings.of(Localizations.localeOf(context));
    final group = feed.groups.where((g) => g.id == feed.groupId).firstOrNull;

    Widget buildProfiles({required bool scrollable}) {
      if (!linked) {
        return NikoBanner(icon: NikoIcons.alert, title: strings.storeNoLink);
      } else if (!feed.loaded) {
        return const SizedBox.shrink();
      } else if (feed.profiles.isEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.groupEmpty, style: NikoType.body.style(colors.ink2)),
            const SizedBox(height: NikoSpace.s4),
            NikoPrimaryButton(label: strings.addFromLink, onPressed: onAdd),
          ],
        );
      }
      final share = !feed.shownIsNode;
      final listed = feed.listed;
      if (listed.isEmpty) return Text(strings.profilesNotFound, style: NikoType.body.style(colors.ink2));
      final movable = feed.movable;
      // before which one is told only in the group's own order, with all of them seen
      final ordered = movable && feed.sort == ProfileSort.own && feed.query.isEmpty;
      // neither has a link: they are parts of this computer's own ways
      bool hasLink(ProfileRow p) => p.type != 'chain' && p.type != 'shadowtls';
      Widget row(int i) {
        final p = listed[i];
        final row = _ProfileRow(
          key: ValueKey(p.id),
          profile: p,
          test: feed.testOf(p),
          note: p.type == 'naive' && (feed.nodeOfGroup(p.groupId)?.provenOnly ?? false) ? strings.nodeProvenOnly : '',
          selected: p.id == feed.selected,
          divider: i > 0,
          onPressed: () => feed.select(p.id),
          onDelete: () => feed.delete(p),
          onShare: share && hasLink(p) ? () => feed.share(p, copyText) : null,
          onShareDialog: share && hasLink(p) ? () => feed.openShare(p) : null,
          onEdit: share && onEdit != null ? () => onEdit!(p) : null,
        );
        if (!movable) return row;
        return _MovedRow(
          key: ValueKey(p.id),
          profile: p,
          onDrop: ordered ? (moved) => feed.move(moved, groupId: p.groupId, before: p.id) : null,
          child: row,
        );
      }

      final card = Semantics(
        container: true,
        explicitChildNodes: true,
        label: strings.profilesList,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(NikoRadius.md),
          child: ColoredBox(
            color: colors.surface1,
            child: scrollable
                ? ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: listed.length,
                    itemBuilder: (context, i) => row(i),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (var i = 0; i < listed.length; i++) row(i)],
                  ),
          ),
        ),
      );
      return scrollable ? Flexible(child: card) : card;
    }

    final title = Semantics(
      header: true,
      child: Text(
        group == null ? strings.sectionNodes : groupName(group, strings),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: NikoType.title.style(colors.ink),
      ),
    );

    List<Widget> detailChildren({required bool scrollable}) => [
          // D-PROFILE-01: a profile made by hand, in a group of the user's
          if (onNew != null && linked && feed.shownTakesProfiles)
            Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: NikoSpace.s3),
                if (group != null && feed.takesSettings(group)) ...[
                  NikoGhostButton(label: strings.groupSettings, onPressed: () => feed.openGroup(group)),
                  const SizedBox(width: NikoSpace.s2),
                ],
                NikoTonalButton(label: strings.profileNew, onPressed: onNew),
              ],
            )
          else if (group != null && linked && feed.takesSettings(group))
            Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: NikoSpace.s3),
                NikoTonalButton(label: strings.groupSettings, onPressed: () => feed.openGroup(group)),
              ],
            )
          else
            title,
          if (group != null && linked && feed.nodeOfGroup(group.id) != null) ...[
            const SizedBox(height: NikoSpace.s2),
            NodeCard(
              key: ValueKey('node-${group.nodeId}'),
              node: feed.nodeOfGroup(group.id)!,
              strings: strings,
              onUpdate: () => feed.refreshNode(group.nodeId),
              onDelete: () => feed.deleteNode(group.nodeId),
              onCheck: feed.checkable ? () => feed.openCheck(feed.nodeOfGroup(group.id)) : null,
              onLan: () => feed.openLan(group.nodeId),
              onAdmin: onAdmin == null ? null : () => onAdmin!(feed.nodeOfGroup(group.id)!),
            ),
            if (settings case final settings?)
              if (feed.nodeRules[group.nodeId]?.news case final news? when !settings.rulesRead(group.nodeId, news.id)) ...[
                const SizedBox(height: NikoSpace.s3),
                NodeRulesBanner(
                  name: groupName(group, strings),
                  news: news,
                  strings: strings,
                  onRead: () {
                    settings.readRules(group.nodeId, news.id);
                    unawaited(settings.save());
                  },
                ),
              ],
          ] else if (group?.info case final info? when linked) ...[
            const SizedBox(height: NikoSpace.s2),
            _SubscriptionLine(
              info: info,
              strings: strings,
              onUpdate: info.updating ? null : () => feed.refresh(group!.id),
            ),
          ],
          // D-MAIN-08, D-PROFILE-06: the group's profiles tested without a connection
          if (group != null && linked && feed.testable && feed.profiles.isNotEmpty) ...[
            const SizedBox(height: NikoSpace.s3),
            _TestBar(feed: feed, strings: strings),
          ],
          if (linked && !feed.shownIsNode && (feed.unanswering.isNotEmpty || feed.repeated.isNotEmpty)) ...[
            const SizedBox(height: NikoSpace.s2),
            _CleanBar(key: ValueKey('clean-${feed.groupId}'), feed: feed, strings: strings),
          ],
          if (linked && feed.profiles.any((p) => p.up + p.down > 0)) ...[
            const SizedBox(height: NikoSpace.s2),
            _TrafficBar(feed: feed, strings: strings),
          ],
          if (linked && feed.profiles.length >= _searchFrom) ...[
            const SizedBox(height: NikoSpace.s3),
            _FindBar(key: ValueKey('find-${feed.groupId}'), feed: feed, strings: strings),
          ],
          const SizedBox(height: NikoSpace.s4),
          if (feed.error.isNotEmpty) ...[
            NikoBanner(icon: NikoIcons.alert, title: strings.storeUnreachable, text: feed.error, danger: true),
            const SizedBox(height: NikoSpace.s4),
          ],
          buildProfiles(scrollable: scrollable),
          if (linked && feed.shownRules != null) ...[
            const SizedBox(height: NikoSpace.s6),
            NodeRulesSection(
              info: feed.shownRules!,
              strings: strings,
              onRule: feed.openRule,
              onLists: () => feed.openLists(open: true),
            ),
          ],
          if (feed.deleted case final gone?) ...[
            const SizedBox(height: NikoSpace.s4),
            NikoSnackbar(text: strings.profileDeleted(gone.saved.row.name), action: strings.undo, onAction: feed.undo),
          ] else if (feed.copied case final name?) ...[
            const SizedBox(height: NikoSpace.s4),
            NikoSnackbar(text: strings.linkCopied(name)),
          ] else if (feed.testError case final why?) ...[
            const SizedBox(height: NikoSpace.s4),
            NikoSnackbar(text: '${strings.testFailed}: $why'),
          ] else if (feed.updated case final line?) ...[
            const SizedBox(height: NikoSpace.s4),
            NikoSnackbar(
              text: !feed.updateFailed
                  ? line
                  : group?.nodeId.isNotEmpty == true
                      ? '${strings.nodeUpdateFailed}: $line'
                      : '${strings.subscriptionUpdateFailed}: $line',
            ),
          ],
        ];

    final layout = LayoutBuilder(
      builder: (context, constraints) {
        final pad = constraints.maxWidth < NikoHeader.narrow ? NikoSpace.s4 : NikoSpace.s8;
        final available = constraints.maxWidth - 2 * pad;
        // two-column layout from 840 px up (matches SettingsScreen); below that groups stack above profiles
        if (constraints.maxWidth >= 840) {
          return Padding(
            padding: EdgeInsets.fromLTRB(pad, NikoSpace.s4, pad, NikoSpace.s8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 260,
                  child: _Groups(feed: feed, strings: strings, onAdd: linked ? onAdd : null, scrollable: true),
                ),
                const SizedBox(width: NikoSpace.s6),
                Expanded(
                  child: CustomScrollView(
                    slivers: [SliverList.list(children: detailChildren(scrollable: false))],
                  ),
                ),
              ],
            ),
          );
        }
        final groupWidth = available > 0 ? math.min(available, 320.0) : 320.0;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, NikoSpace.s4, pad, NikoSpace.s8),
              sliver: SliverList.list(
                children: [
                  Align(
                    alignment: AlignmentDirectional.topStart,
                    child: SizedBox(
                      width: groupWidth,
                      child: _Groups(feed: feed, strings: strings, onAdd: linked ? onAdd : null, scrollable: false),
                    ),
                  ),
                  const SizedBox(height: NikoSpace.s6),
                  ...detailChildren(scrollable: false),
                ],
              ),
            ),
          ],
        );
      },
    );
    final rules = linked ? feed.shownRules : null;
    if (rules != null && feed.listsOpen) {
      return Stack(children: [layout, RuleListsDialog(feed: feed, lists: rules.lists, strings: strings)]);
    }
    if (feed.openedRule case final index? when rules != null && index < rules.rules.length) {
      return Stack(
        children: [
          layout,
          NodeRuleDialog(rule: rules.rules[index], strings: strings, onClose: () => feed.openRule(null)),
        ],
      );
    }
    if (feed.groupForm case final form? when linked) {
      return Stack(
        children: [layout, GroupDialog(key: ValueKey('group-${form.id}'), feed: feed, group: form, strings: strings)],
      );
    }
    if (feed.checkedNode case final node? when linked) {
      return Stack(
        children: [
          layout,
          NodeCheckDialog(
            key: ValueKey('check-${node.id}'),
            name: node.name,
            host: node.host,
            profiles: {for (final p in feed.profiles) p.id: p.name},
            strings: strings,
            check: () => feed.checkNode(node),
            copy: copyText,
            onClose: () => feed.openCheck(null),
          ),
        ],
      );
    }
    if (feed.nodes.where((n) => n.id == feed.lanNode).firstOrNull case final node? when linked) {
      return Stack(
        children: [
          layout,
          NodeLanDialog(
            key: ValueKey('lan-${node.id}'),
            node: node,
            strings: strings,
            running: feed.coreRuns,
            onShow: (show) => feed.showOnLan(node.id, show: show),
            ports: feed.lanPorts,
            savePorts: feed.openLanPorts,
            home: feed.home,
            direct: feed.lanDirect,
            onDirect: (on) => feed.linkDirectly(on: on),
            onTrust: feed.trustNetwork,
            onForget: feed.forgetNetwork,
            copy: copyText,
            onClose: () => feed.openLan(null),
          ),
        ],
      );
    }
    final sharing = feed.sharing;
    if (sharing == null) return layout;
    return Stack(
      children: [
        layout,
        ShareDialog(
          key: ValueKey('share-${sharing.id}'),
          name: sharing.name,
          strings: strings,
          load: () => feed.linkOf(sharing),
          loadConfig: feed.exportsConfig ? () => feed.configOf(sharing) : null,
          copy: copyText,
          onClose: feed.closeShare,
        ),
      ],
    );
  }
}

/// A group's name: the ungrouped one is the window's to name.
String groupName(GroupRow group, NikoStrings strings) =>
    group.ungrouped || group.name.isEmpty ? strings.groupOwn : group.name;

/// What a subscription's provider said of it: the traffic used of the allowed (or used alone), the expiry; empty
/// where it said nothing.
String subscriptionUsage(SubscriptionInfo info, NikoStrings strings) => [
      if (info.total > 0)
        strings.subscriptionTraffic(formatBytes(info.used), formatBytes(info.total))
      else if (info.used > 0)
        strings.subscriptionUsed(formatBytes(info.used)),
      if (info.expire > 0) strings.subscriptionExpires(formatDate(DateTime.fromMillisecondsSinceEpoch(info.expire * 1000))),
    ].join(' · ');

/// What a node's last subscription said of the user (D-NODE-04, D-MAIN-13): the traffic used of the limit, used up,
/// the term; empty where it said nothing.
String nodeUsage(NodeRow node, NikoStrings strings) {
  String at(int seconds) => formatDate(DateTime.fromMillisecondsSinceEpoch(seconds * 1000));
  final traffic = node.traffic;
  return [
    if (traffic != null && traffic.exhausted)
      traffic.reset > 0 ? strings.nodeTrafficExhausted(at(traffic.reset)) : strings.nodeTrafficExhaustedAdmin
    else if (traffic != null && traffic.limit > 0)
      [
        strings.nodeTraffic(formatBytes(traffic.used), formatBytes(traffic.limit)),
        if (traffic.reset > 0) strings.nodeTrafficReset(at(traffic.reset)),
      ].join(', '),
    if (node.expires > 0) strings.subscriptionExpires(at(node.expires)),
  ].join(' · ');
}

/// When a node's subscription came, and when the next comes (D-NODE-05).
String nodeUpdates(NodeRow node, NikoStrings strings) {
  String at(int seconds) => formatMoment(DateTime.fromMillisecondsSinceEpoch(seconds * 1000));
  return [
    node.updated > 0 ? strings.nodeUpdated(at(node.updated)) : strings.nodeNever,
    if (node.nextUpdate > 0 && !node.refused) strings.nodeNext(at(node.nextUpdate)),
  ].join(' · ');
}

/// A node's card under its group's title (D-NODE-01…07): its owner's note, what its subscription said of the user,
/// when it came and comes next, that it is signed, what keeps it from updating; its update, and its removal after a
/// word that only a new invite brings it back.
class NodeCard extends StatefulWidget {
  const NodeCard({
    super.key,
    required this.node,
    required this.strings,
    required this.onUpdate,
    required this.onDelete,
    this.onAdmin,
    this.onCheck,
    this.onLan,
  });

  final NodeRow node;
  final NikoStrings strings;
  final VoidCallback onUpdate;
  final VoidCallback onDelete;
  final VoidCallback? onAdmin;

  /// Opens the check of its channel; null with a daemon that has none.
  final VoidCallback? onCheck;

  /// Opens the network of the user's devices on it; shown where the node offers one or the user chose once.
  final VoidCallback? onLan;

  @override
  State<NodeCard> createState() => _NodeCardState();
}

class _NodeCardState extends State<NodeCard> {
  bool _confirming = false;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = widget.strings;
    final node = widget.node;
    final usage = nodeUsage(node, strings);
    final problems = [
      if (node.failed > 0 && !node.refused)
        [strings.nodeFailing(node.failed), if (node.error.isNotEmpty) node.error].join(': '),
      if (node.clockSkew.abs() > 30) strings.nodeClock(node.clockSkew),
      if (node.minVersion.isNotEmpty && node.refusedVersion) strings.nodeMinVersion(node.minVersion),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // D-NODE-03: the owner's words, as plain text in an isolate of their own direction
        if (node.note.isNotEmpty)
          Text('\u2068${node.note}\u2069', maxLines: 3, overflow: TextOverflow.ellipsis, style: NikoType.body.style(colors.ink)),
        if (usage.isNotEmpty)
          Text(
            usage,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: NikoType.bodySm.style(node.traffic?.exhausted == true ? colors.danger : colors.ink2),
          ),
        Text(nodeUpdates(node, strings), maxLines: 2, overflow: TextOverflow.ellipsis, style: NikoType.bodySm.style(colors.ink2)),
        if (node.subscription && node.updated > 0)
          Text(strings.nodeSigned, maxLines: 2, style: NikoType.bodySm.style(colors.ink2)),
        const SizedBox(height: NikoSpace.s3),
        Wrap(
          spacing: NikoSpace.s2,
          runSpacing: NikoSpace.s2,
          children: [
            NikoTonalButton(
              label: node.updating ? strings.subscriptionUpdating : strings.subscriptionUpdate,
              onPressed: node.updating || node.refused || node.unreadable || !node.subscription ? null : widget.onUpdate,
            ),
            if (widget.onCheck != null && !node.unreadable)
              NikoTonalButton(label: strings.nodeCheck, onPressed: widget.onCheck),
            if (widget.onLan != null && node.lan != null && !node.unreadable)
              NikoTonalButton(label: strings.lan, onPressed: widget.onLan),
            if (node.admin && !node.unreadable && widget.onAdmin != null)
              NikoTonalButton(label: strings.nodeManage, onPressed: widget.onAdmin),
            NikoGhostButton(label: strings.nodeDelete, onPressed: () => setState(() => _confirming = true)),
          ],
        ),
        if (node.refused || node.unreadable) ...[
          const SizedBox(height: NikoSpace.s3),
          NikoBanner(icon: NikoIcons.alert, title: node.unreadable ? strings.nodeUnreadable : strings.nodeRefused, danger: true),
        ],
        for (final problem in problems) ...[
          const SizedBox(height: NikoSpace.s2),
          NikoBanner(icon: NikoIcons.alert, title: problem),
        ],
        // D-NODE-07: removed only after the word that a new invite alone brings it back
        if (_confirming) ...[
          const SizedBox(height: NikoSpace.s3),
          NikoBanner(icon: NikoIcons.trash, title: strings.nodeDeleteConfirm(node.name), danger: true),
          const SizedBox(height: NikoSpace.s2),
          Row(
            children: [
              NikoPrimaryButton(
                label: strings.nodeDelete,
                onPressed: () {
                  setState(() => _confirming = false);
                  widget.onDelete();
                },
              ),
              const SizedBox(width: NikoSpace.s3),
              NikoGhostButton(label: strings.cancel, onPressed: () => setState(() => _confirming = false)),
            ],
          ),
        ],
      ],
    );
  }
}

/// A subscription's group under its title: what the provider said, when it was updated, its announcement, and the
/// update on demand (disabled while one runs).
class _SubscriptionLine extends StatelessWidget {
  const _SubscriptionLine({required this.info, required this.strings, required this.onUpdate});

  final SubscriptionInfo info;
  final NikoStrings strings;
  final VoidCallback? onUpdate;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final when = info.lastUpdated > 0
        ? strings.subscriptionUpdated(formatMoment(DateTime.fromMillisecondsSinceEpoch(info.lastUpdated * 1000)))
        : strings.subscriptionNever;
    final usage = subscriptionUsage(info, strings);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(usage.isEmpty ? when : '$usage · $when',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: NikoType.bodySm.style(colors.ink2)),
              if (info.announce.isNotEmpty)
                Text(info.announce, maxLines: 2, overflow: TextOverflow.ellipsis, style: NikoType.bodySm.style(colors.ink2)),
            ],
          ),
        ),
        const SizedBox(width: NikoSpace.s3),
        NikoTonalButton(
          label: info.updating ? strings.subscriptionUpdating : strings.subscriptionUpdate,
          onPressed: onUpdate,
        ),
      ],
    );
  }
}

/// The panel of groups (m-list with its title): the one shown on surface-2.
class _Groups extends StatelessWidget {
  const _Groups({required this.feed, required this.strings, required this.onAdd, required this.scrollable});

  final ProfilesFeed feed;
  final NikoStrings strings;
  final VoidCallback? onAdd;
  final bool scrollable;

  Widget _row(GroupRow g) => _GroupRow(
        key: ValueKey(g.id),
        name: groupName(g, strings),
        sub: g.ungrouped
            ? strings.groupOwnSub(g.profiles)
            : g.nodeId.isNotEmpty
                ? [
                    strings.groupNodeSub(g.profiles),
                    if (feed.nodeOfGroup(g.id) case final node?) nodeUsage(node, strings),
                  ].where((part) => part.isNotEmpty).join(' · ')
                : g.subscription
                    ? [
                        strings.groupSubscriptionSub(g.profiles),
                        if (g.info case final info?) subscriptionUsage(info, strings),
                      ].where((part) => part.isNotEmpty).join(' · ')
                    : strings.groupBasicSub(g.profiles),
        chosen: g.id == feed.groupId,
        onPressed: () => feed.choose(g.id),
        takes: (p) => feed.takesMoved(p, g),
        onDrop: (p) => feed.move(p, groupId: g.id),
      );

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(NikoRadius.md),
      child: ColoredBox(
        color: colors.surface1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(NikoSpace.s5, NikoSpace.s3, NikoSpace.s3, NikoSpace.s1),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(header: true, child: Text(strings.groups, style: NikoType.headline.style(colors.ink))),
                  ),
                  NikoIconButton(icon: NikoIcons.plus, label: strings.add, tonal: true, onPressed: onAdd),
                ],
              ),
            ),
            if (scrollable)
              Flexible(
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: feed.groups.length,
                  itemBuilder: (context, i) => _row(feed.groups[i]),
                ),
              )
            else
              for (final g in feed.groups) _row(g),
            if (onAdd != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(NikoSpace.s2, NikoSpace.s1, NikoSpace.s2, 0),
                child: Wrap(
                  children: [
                    NikoGhostButton(label: strings.groupNew, onPressed: feed.openGroup),
                    if (feed.hasUpdates)
                      NikoGhostButton(
                        label: feed.refreshingAll ? strings.subscriptionUpdating : strings.groupsUpdateAll,
                        onPressed: feed.refreshingAll ? null : () => feed.refreshAll(strings.groupsUpdated),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: NikoSpace.s2),
          ],
        ),
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({
    super.key,
    required this.name,
    required this.sub,
    required this.chosen,
    required this.onPressed,
    required this.takes,
    required this.onDrop,
  });

  final String name;
  final String sub;
  final bool chosen;
  final VoidCallback onPressed;

  /// Whether a profile dragged here is taken, and what is done with it.
  final bool Function(ProfileRow profile) takes;
  final void Function(ProfileRow profile) onDrop;

  @override
  Widget build(BuildContext context) => DragTarget<ProfileRow>(
        onWillAcceptWithDetails: (drag) => takes(drag.data),
        onAcceptWithDetails: (drag) => onDrop(drag.data),
        builder: (context, over, _) => _row(context, over.isNotEmpty),
      );

  Widget _row(BuildContext context, bool over) {
    final colors = NikoTheme.of(context);
    return Semantics(
      selected: chosen,
      button: true,
      label: '$name, $sub',
      excludeSemantics: true,
      child: NikoPressable(
        radius: 0,
        onPressed: onPressed,
        builder: (context, state) => ColoredBox(
          color: chosen || over || state.pressed ? colors.surface2 : const Color(0x00000000),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s5, vertical: NikoSpace.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NikoType.body.style(colors.ink, weight: chosen ? FontWeight.w600 : null)),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: NikoType.bodySm.style(colors.ink2)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The label of a bean's type in a row's tag: the app's names, VMess's bean holding VLESS too.
String typeLabel(String type, NikoStrings strings) => switch (type) {
      'vmess' => 'V2Ray',
      'ss' => 'Shadowsocks',
      'socks' => 'SOCKS',
      'hysteria' => 'Hysteria',
      'trojan' => 'Trojan',
      'trojan-go' => 'Trojan-Go',
      'naive' => 'naive',
      'tuic' => 'TUIC',
      'anytls' => 'AnyTLS',
      'mieru' => 'Mieru',
      'http' => 'HTTP',
      'ssh' => 'SSH',
      'wg' => 'WireGuard',
      'shadowtls' => 'ShadowTLS',
      'chain' => strings.profileChain,
      _ => type,
    };

/// A profile as a row (m-row): the radio of the selected one, its name, its type and address under it.
class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    super.key,
    required this.profile,
    this.test,
    this.note = '',
    required this.selected,
    required this.divider,
    required this.onPressed,
    required this.onDelete,
    this.onShare,
    this.onShareDialog,
    this.onEdit,
  });

  final ProfileRow profile;

  /// Its test, the running one's or its last; null: none (D-MAIN-12)
  final ProfileTest? test;

  /// Why it does not work here, under it; empty: nothing to say.
  final String note;
  final bool selected;
  final bool divider;
  final VoidCallback onPressed;
  final VoidCallback onDelete;
  /// null: no link to copy (a node's profile)
  final VoidCallback? onShare;

  /// null: no link to give (a node's profile): «Поделиться», the link and its QR code in a dialog
  final VoidCallback? onShareDialog;

  /// Opens it in the editor; null: not edited here (a node's profile)
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = NikoStrings.of(Localizations.localeOf(context));
    final traffic = profile.up + profile.down > 0 ? formatTraffic(profile.up, profile.down) : '';
    final body = Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: [
        profile.name,
        typeLabel(profile.type, strings),
        // a chain has no server of its own
        if (profile.address.isNotEmpty) profile.address,
        if (traffic.isNotEmpty) traffic,
        if (note.isNotEmpty) note,
      ].join(', '),
      excludeSemantics: true,
      child: NikoPressable(
        radius: 0,
        onPressed: onPressed,
        builder: (context, state) => ColoredBox(
          color: state.pressed ? colors.surface2 : const Color(0x00000000),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(NikoSpace.s4, NikoSpace.s3, NikoSpace.s2, NikoSpace.s3),
              child: Row(
                children: [
                  NikoRadio(on: selected),
                  const SizedBox(width: NikoSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NikoType.body.style(colors.ink, weight: selected ? FontWeight.w600 : null)),
                        const SizedBox(height: 2),
                        // the traffic goes under the address where the two do not fit in a line
                        Wrap(
                          spacing: NikoSpace.s3,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                NikoTag(typeLabel(profile.type, strings)),
                                const SizedBox(width: NikoSpace.s2),
                                Flexible(
                                  child: Text(profile.address,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: NikoType.code.style(colors.ink2)),
                                ),
                              ],
                            ),
                            if (traffic.isNotEmpty)
                              Text(traffic,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: NikoType.bodySm.style(colors.ink2)),
                          ],
                        ),
                        if (note.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(note, style: NikoType.bodySm.style(colors.ink2)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return CustomPaint(
      foregroundPainter: divider ? _Hairline(colors.line) : null,
      child: Row(
        children: [
          Expanded(child: body),
          // D-MAIN-12
          if (test case final test?) PingBadge(test: test, strings: strings),
          if (onShare != null)
            NikoIconButton(
              icon: NikoIcons.copy,
              label: strings.profileShare(profile.name),
              muted: true,
              small: true,
              onPressed: onShare,
            ),
          if (onShareDialog != null)
            NikoIconButton(
              icon: NikoIcons.export,
              label: strings.shareOpen(profile.name),
              muted: true,
              small: true,
              onPressed: onShareDialog,
            ),
          NikoIconButton(
            icon: NikoIcons.trash,
            label: strings.profileDelete(profile.name),
            muted: true,
            small: true,
            onPressed: onDelete,
          ),
          // the chevron of a row that opens something: the profile in the editor
          if (onEdit != null)
            NikoIconButton(
              icon: NikoIcons.chevronRight,
              label: strings.profileEdit(profile.name),
              muted: true,
              small: true,
              onPressed: onEdit,
            ),
          const SizedBox(width: NikoSpace.s2),
        ],
      ),
    );
  }
}

/// From how many profiles on a group's list is searched and sorted.
const _searchFrom = 6;

/// A row that can be dragged: onto a group in the panel, or before another row ([onDrop]).
class _MovedRow extends StatelessWidget {
  const _MovedRow({super.key, required this.profile, required this.onDrop, required this.child});

  final ProfileRow profile;
  final void Function(ProfileRow moved)? onDrop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final row = Draggable<ProfileRow>(
      data: profile,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: DecoratedBox(
        decoration: BoxDecoration(color: colors.ink, borderRadius: BorderRadius.circular(NikoRadius.md)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4, vertical: NikoSpace.s2),
          child: Text(profile.name, style: NikoType.body.style(colors.surface1)),
        ),
      ),
      child: child,
    );
    final drop = onDrop;
    if (drop == null) return row;
    return DragTarget<ProfileRow>(
      onWillAcceptWithDetails: (drag) => drag.data.id != profile.id,
      onAcceptWithDetails: (drag) => drop(drag.data),
      builder: (context, over, _) => CustomPaint(
        foregroundPainter: over.isEmpty ? null : _DropLine(colors.ink),
        child: row,
      ),
    );
  }
}

/// Where a dragged row goes: a line over the one it comes before.
class _DropLine extends CustomPainter {
  const _DropLine(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 2), Paint()..color = color);

  @override
  bool shouldRepaint(_DropLine old) => old.color != color;
}

/// The search in a group's list, and its order.
class _FindBar extends StatelessWidget {
  const _FindBar({super.key, required this.feed, required this.strings});

  final ProfilesFeed feed;
  final NikoStrings strings;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: NikoSpace.s3,
        runSpacing: NikoSpace.s2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(width: 240, child: NikoSearchField(label: strings.profilesSearch, onChanged: feed.search)),
          NikoSegmented<ProfileSort>(
            label: strings.profilesSort,
            choices: [
              (ProfileSort.own, strings.sortOwn),
              (ProfileSort.name, strings.sortName),
              (ProfileSort.ping, strings.sortPing),
            ],
            value: feed.sort,
            onChanged: feed.sortBy,
            cell: 100,
          ),
        ],
      );
}

/// What the group's profiles carried in all, and its reset.
class _TrafficBar extends StatelessWidget {
  const _TrafficBar({required this.feed, required this.strings});

  final ProfilesFeed feed;
  final NikoStrings strings;

  @override
  Widget build(BuildContext context) {
    final up = feed.profiles.fold(0, (sum, p) => sum + p.up);
    final down = feed.profiles.fold(0, (sum, p) => sum + p.down);
    return Row(
      children: [
        Flexible(
          child: Text(
            strings.groupTraffic(formatTraffic(up, down)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NikoType.bodySm.style(NikoTheme.of(context).ink2),
          ),
        ),
        const SizedBox(width: NikoSpace.s2),
        NikoGhostButton(label: strings.groupTrafficClear, onPressed: () => unawaited(feed.clearTraffic())),
      ],
    );
  }
}

/// Deletes the profiles that do not answer, or the repeated ones, after a word.
class _CleanBar extends StatefulWidget {
  const _CleanBar({super.key, required this.feed, required this.strings});

  final ProfilesFeed feed;
  final NikoStrings strings;

  @override
  State<_CleanBar> createState() => _CleanBarState();
}

class _CleanBarState extends State<_CleanBar> {
  /// What is asked about: the rows as they were when it was, so that nothing else is deleted.
  List<ProfileRow>? _asked;

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final feed = widget.feed;
    if (_asked case final rows?) {
      final names = rows.take(5).map((p) => '\u2068${p.name}\u2069').join(', ');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NikoBanner(
            icon: NikoIcons.trash,
            title: strings.cleanConfirm(rows.length),
            text: rows.length > 5 ? '$names…' : names,
            danger: true,
          ),
          const SizedBox(height: NikoSpace.s2),
          Row(
            children: [
              NikoPrimaryButton(
                label: strings.cleanDelete,
                onPressed: () {
                  setState(() => _asked = null);
                  feed.deleteAll(rows);
                },
              ),
              const SizedBox(width: NikoSpace.s3),
              NikoGhostButton(label: strings.cancel, onPressed: () => setState(() => _asked = null)),
            ],
          ),
        ],
      );
    }
    final silent = feed.unanswering;
    final repeated = feed.repeated;
    // a running test may still change what does not answer
    final idle = feed.testingGroup == 0;
    return Wrap(
      spacing: NikoSpace.s2,
      children: [
        if (silent.isNotEmpty)
          NikoGhostButton(
            label: strings.cleanSilent(silent.length),
            onPressed: idle ? () => setState(() => _asked = silent) : null,
          ),
        if (repeated.isNotEmpty)
          NikoGhostButton(label: strings.cleanRepeated(repeated.length), onPressed: () => setState(() => _asked = repeated)),
      ],
    );
  }
}

/// The group's test (D-MAIN-08, D-PROFILE-06): «Проверить все», a TCP ping of each server, and «URL-тест», a
/// request through each profile, which the daemon runs for its owner alone; «Остановить» while it runs. One test at a
/// time: another group's waits for it.
class _TestBar extends StatelessWidget {
  const _TestBar({required this.feed, required this.strings});

  final ProfilesFeed feed;
  final NikoStrings strings;

  @override
  Widget build(BuildContext context) {
    if (feed.testingGroup != 0 && feed.testingGroup == feed.groupId) {
      return Row(children: [NikoTonalButton(label: strings.testStop, onPressed: feed.stopTest)]);
    }
    final idle = feed.testingGroup == 0;
    return Row(
      children: [
        NikoTonalButton(label: strings.testAll, onPressed: idle ? () => feed.testGroup() : null),
        const SizedBox(width: NikoSpace.s2),
        NikoGhostButton(label: strings.testUrl, onPressed: idle ? () => feed.testGroup(url: true) : null),
      ],
    );
  }
}

/// D-MAIN-12: a profile's ping in its row, as the app's list shows it: the time in mono, in the secondary ink, with
/// bars by it (3 under 300 ms, 2 under 800, else 1); or «не отвечает» in the danger colour, why in its label.
class PingBadge extends StatelessWidget {
  const PingBadge({super.key, required this.test, required this.strings});

  final ProfileTest test;
  final NikoStrings strings;

  /// How many of the 3 bars a time fills.
  static int bars(int ms) => ms < 300 ? 3 : (ms < 800 ? 2 : 1);

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    if (!test.available) {
      return Semantics(
        label: strings.pingFailedSemantics(test.error),
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s2),
          child: Text(strings.pingNoAnswer, maxLines: 1, style: NikoType.code.style(colors.danger)),
        ),
      );
    }
    final filled = bars(test.pingMs);
    return Semantics(
      label: strings.pingSemantics(test.pingMs, filled),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.pingMs(test.pingMs), maxLines: 1, style: NikoType.code.style(colors.ink2)),
            const SizedBox(width: NikoSpace.s1),
            CustomPaint(size: const Size(13, 10), painter: _PingBars(filled, colors.ink, colors.lineStrong)),
          ],
        ),
      ),
    );
  }
}

/// Three bars growing to the right, [filled] of them in [on], the rest in [off].
class _PingBars extends CustomPainter {
  _PingBars(this.filled, this.on, this.off);

  final int filled;
  final Color on;
  final Color off;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 3.0, gap = 2.0;
    for (var i = 0; i < 3; i++) {
      final height = size.height * (i + 2) / 4;
      canvas.drawRect(
        Rect.fromLTWH(i * (width + gap), size.height - height, width, height),
        Paint()..color = i < filled ? on : off,
      );
    }
  }

  @override
  bool shouldRepaint(_PingBars old) => filled != old.filled || on != old.on || off != old.off;
}

/// m-row + m-row::before: the hairline at the row's top, from space-4 to the end.
class _Hairline extends CustomPainter {
  _Hairline(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Rect.fromLTWH(NikoSpace.s4, 0, size.width - NikoSpace.s4, NikoStroke.hairline), Paint()..color = color);

  @override
  bool shouldRepaint(_Hairline oldDelegate) => color != oldDelegate.color;
}

/// Puts text on the system clipboard.
Future<void> copyText(String text) => Clipboard.setData(ClipboardData(text: text));
