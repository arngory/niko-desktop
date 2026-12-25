import 'package:flutter/widgets.dart';

import '../daemon/daemon.dart';
import '../l10n/strings.dart';
import '../state/profiles_feed.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/controls.dart';
import '../ui/dialog.dart';
import '../ui/fields.dart';
import '../ui/format.dart';
import '../ui/icons.dart';
import '../ui/list.dart';

String _day(int seconds) => formatDate(DateTime.fromMillisecondsSinceEpoch(seconds * 1000));
String _moment(int seconds) => formatMoment(DateTime.fromMillisecondsSinceEpoch(seconds * 1000));

/// A rule's set as a person reads it: an app's set by its names, a set of the lists by its kind and country, the
/// node's own set by its name; the tag where nothing names it. A name the node or the lists wrote stands in an isolate
/// of its own direction.
String nodeRuleTitle(NodeRuleRow rule, NikoStrings strings) {
  String apart(String text) => '\u2068$text\u2069';
  if (rule.isOwn) return apart(rule.set.substring('own:'.length));
  if (rule.setNames.isNotEmpty) return apart(rule.setNames.join(', '));
  final country = rule.setCountry.isEmpty ? null : strings.country(rule.setCountry);
  return switch (rule.setKind) {
    'ads' => country == null ? strings.nodeRuleTitleAds : strings.nodeRuleTitleAdsIn(country),
    'blocked' when country != null => strings.nodeRuleTitleBlocked(country),
    'inside-only' when country != null => strings.nodeRuleTitleInsideOnly(country),
    'country' when country != null => strings.nodeRuleTitleCountry(country),
    'cdn' => strings.nodeRuleTitleCdn(rule.set.replaceFirst('cdn-', '')),
    _ => apart(rule.set),
  };
}

String _relayName(String country, NikoStrings strings) =>
    country.isEmpty ? strings.nodeRuleDoRelayUnknown : strings.nodeRuleDoRelay(country);

String _relayFallback(NodeRuleRow rule, NikoStrings strings) =>
    rule.fallback == 'node' ? strings.nodeRuleDoNode : strings.nodeRuleDoBlock;

/// What is done with the rule's set, short. A rule that does not lead to its relay from this computer does what it is set
/// to do without one, and that is what is said.
String nodeRuleDoes(NodeRuleRow rule, NikoStrings strings) => switch (rule.action) {
      'block' => strings.nodeRuleDoBlock,
      'node' => strings.nodeRuleDoNode,
      'direct' => strings.nodeRuleDoDirect,
      'relay' => rule.relayed ? _relayName(rule.relayCountry.toUpperCase(), strings) : _relayFallback(rule, strings),
      final other => other,
    };

/// The rule's state in words: in force, waiting, or not applied and why.
String nodeRuleState(NodeRuleRow rule, NikoStrings strings) => switch (rule.state) {
      'ok' => strings.nodeRuleStateOk,
      'waiting' => rule.reason == 'direct-waits' ? strings.nodeRuleStateDirectWaits : strings.nodeRuleStateWaiting,
      'not-found' => strings.nodeRuleStateNotFound,
      _ => switch (rule.reason) {
          'cdn' => strings.nodeRuleStateCdn,
          'relay-not-inside-only' => strings.nodeRuleStateRelayNotInsideOnly,
          'relay-own' => strings.nodeRuleStateRelayOwn,
          'relay-other-country' => strings.nodeRuleStateRelayOtherCountry,
          'own-tag' => strings.nodeRuleStateOwnTag,
          'unknown-action' => strings.nodeRuleStateUnknownAction,
          _ => strings.nodeRuleStateDropped,
        },
    };

/// What a node's own set holds: its names, its subnets and the share of the addresses they cover. [short]: on a row,
/// where the share says more than the number of subnets.
String ownSetHolds(OwnSetSize own, NikoStrings strings, {bool short = false}) {
  final parts = [
    if (own.names > 0) strings.nodeRuleOwnNames(own.names),
    if (own.subnets > 0 && !(short && (own.ipv4 > 0 || own.ipv6 > 0))) strings.nodeRuleOwnSubnets(own.subnets),
    if (own.ipv4 > 0) '${_share(own.ipv4, strings)} IPv4',
    if (own.ipv6 > 0) '${_share(own.ipv6, strings)} IPv6',
  ];
  return parts.isEmpty ? strings.nodeRuleOwnEmpty : parts.join(' · ');
}

// a share as a percentage: whole from 10 %, else two significant figures, and «< 0.01 %» below; «100 %» is all of it
String _share(double share, NikoStrings strings) {
  final percent = share * 100;
  if (percent >= 99.995) return '100 %';
  if (percent >= 10) return '${percent.toStringAsFixed(0)} %';
  if (percent < 0.01) return '< ${strings.decimal('0.01')} %';
  // 0.50 is 0.5
  return '${strings.decimal('${double.parse(percent.toStringAsPrecision(2))}'.replaceFirst(RegExp(r'\.0$'), ''))} %';
}

/// The lists' line: version, where from, freshness; «no lists yet» before any.
String ruleListsLine(RuleListsInfo lists, NikoStrings strings) => lists.version == 0
    ? strings.nodeRulesListsNone
    : strings.nodeRulesListsSub(
        '${lists.version}',
        _source(lists.source, strings),
        switch (lists.freshness) {
          'confirmed' => strings.nodeRulesFreshUntil(_day(lists.expires)),
          'expired' => strings.nodeRulesFreshExpired,
          _ => strings.nodeRulesFreshUnconfirmed,
        },
      );

String _source(String source, NikoStrings strings) => switch (source) {
      'node' => strings.nodeRulesSourceNode,
      'github' => strings.nodeRulesSourceGithub,
      'snapshot' => strings.nodeRulesSourceSnapshot,
      _ => source,
    };

/// Rules a node brought new or changed, said once until it is read: which, and what a direct one means.
class NodeRulesBanner extends StatelessWidget {
  const NodeRulesBanner({super.key, required this.name, required this.news, required this.strings, required this.onRead});

  final String name;
  final NodeRulesNote news;
  final NikoStrings strings;
  final VoidCallback onRead;

  // the rest are in the node's own list
  static const _most = 5;

  @override
  Widget build(BuildContext context) {
    final node = '\u2068$name\u2069';
    return NikoBanner(
      icon: NikoIcons.alert,
      title: news.direct ? strings.nodeRulesNewDirect(node) : strings.nodeRulesNew(node),
      text: [
        strings.nodeRulesNewText,
        for (final rule in news.rules.take(_most)) '${nodeRuleTitle(rule, strings)}: ${nodeRuleDoes(rule, strings)}',
        if (news.rules.length > _most) '…',
      ].join('\n'),
      action: strings.nodeRulesRead,
      onAction: onRead,
    );
  }
}

/// «Правила узла» under a node's profiles (P-NodeRules): each rule with its state and what is done with its set, a
/// press opening its words; why they cannot be changed here; and the lists' line, a press opening their state.
class NodeRulesSection extends StatelessWidget {
  const NodeRulesSection({super.key, required this.info, required this.strings, required this.onRule, required this.onLists});

  final NodeRulesInfo info;
  final NikoStrings strings;
  final ValueChanged<int> onRule;
  final VoidCallback onLists;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        NikoSection(
          overline: strings.nodeRules,
          action: Text(strings.nodeRulesLocked, style: NikoType.label.style(colors.ink2)),
          rows: [
            for (final (i, rule) in info.rules.indexed)
              NikoLinkRow(
                title: nodeRuleTitle(rule, strings),
                sub: _sub(rule),
                value: rule.dropped ? strings.nodeRuleDoDropped : nodeRuleDoes(rule, strings),
                divider: i > 0,
                lines: 2,
                onPressed: () => onRule(i),
              ),
          ],
        ),
        const SizedBox(height: NikoSpace.s2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4),
          child: Text(strings.nodeRulesNote, style: NikoType.bodySm.style(colors.ink2)),
        ),
        if (info.restartNeeded) ...[
          const SizedBox(height: NikoSpace.s3),
          NikoBanner(icon: NikoIcons.alert, title: strings.nodeRulesRestart),
        ],
        const SizedBox(height: NikoSpace.s4),
        NikoGroup(
          rows: [
            NikoLinkRow(title: strings.nodeRulesLists, sub: ruleListsLine(info.lists, strings), onPressed: onLists),
          ],
        ),
      ],
    );
  }

  String _sub(NodeRuleRow rule) {
    final state = nodeRuleState(rule, strings);
    return [
      rule.isOwn ? strings.nodeRuleOwnSub(state[0].toLowerCase() + state.substring(1)) : state,
      if (rule.own case final own?) ownSetHolds(own, strings, short: true),
    ].join('\n');
  }
}

/// One rule's words (P-NodeRule): the path, for a relay what the node asks for, the state, the set's tag and what it
/// holds; then what the state waits for and what the path costs.
class NodeRuleDialog extends StatelessWidget {
  const NodeRuleDialog({super.key, required this.rule, required this.strings, required this.onClose});

  final NodeRuleRow rule;
  final NikoStrings strings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final state = nodeRuleState(rule, strings);
    final colon = state.indexOf(': ');
    final why = colon < 0 ? '' : '${state[colon + 2].toUpperCase()}${state.substring(colon + 3)}.';
    final relayCountry = rule.relayCountry.isEmpty ? '' : strings.country(rule.relayCountry);
    final notes = [
      if (rule.state == 'waiting')
        rule.reason == 'direct-waits' ? strings.nodeRuleNoteDirectWaits : strings.nodeRuleNoteWaiting
      else if (rule.state == 'not-found')
        strings.nodeRuleNoteNotFound
      else if (rule.dropped) ...[if (why.isNotEmpty) why, strings.nodeRuleNoteDropped],
      if (rule.state != 'dropped' && rule.action == 'relay')
        ...switch (rule.relayWay) {
          'entry' => [strings.nodeRuleNoteRelay, strings.nodeRuleNoteRelaySees],
          'proof' => [strings.nodeRuleNoteRelayProof],
          'none' => [strings.nodeRuleNoteRelayNone],
          _ => [strings.nodeRuleNoteRelayLater],
        },
      if (rule.state != 'dropped' && rule.action == 'direct') strings.nodeRuleNoteDirect,
    ];
    return NikoDialog(
      title: nodeRuleTitle(rule, strings),
      cancelLabel: strings.close,
      onClose: onClose,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NikoTextRow(
            title: strings.nodeRulePath,
            sub: rule.dropped
                ? strings.nodeRuleDoDropped
                : rule.relayed
                    ? _relayName(relayCountry, strings)
                    : nodeRuleDoes(rule, strings),
          ),
          if (rule.relayed)
            NikoTextRow(title: strings.nodeRuleFallback, sub: _relayFallback(rule, strings))
          else if (rule.action == 'relay')
            NikoTextRow(title: strings.nodeRuleRelayAsked, sub: _relayName(relayCountry, strings)),
          NikoTextRow(title: strings.nodeRuleStateTitle, sub: colon < 0 ? state : state.substring(0, colon)),
          NikoTextRow(title: strings.nodeRuleSetTitle, sub: rule.set, mono: true),
          if (rule.own case final own?) NikoTextRow(title: strings.nodeRuleOwnHolds, sub: ownSetHolds(own, strings)),
          for (final note in notes) ...[
            const SizedBox(height: NikoSpace.s2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4),
              child: Text(note, style: NikoType.bodySm.style(colors.ink2)),
            ),
          ],
          const SizedBox(height: NikoSpace.s4),
        ],
      ),
    );
  }
}

/// The lists' state (P-RulesLists): what needs attention and what to do about it, the version in use, where it came
/// from and how fresh it is, and the check against GitHub with «Проверить сейчас».
class RuleListsDialog extends StatelessWidget {
  const RuleListsDialog({super.key, required this.feed, required this.lists, required this.strings});

  final ProfilesFeed feed;
  final RuleListsInfo lists;
  final NikoStrings strings;

  (String, String) _alarm(RuleListsAlarm alarm) => switch (alarm.code) {
        'node-serves-old-lists' => (
            strings.nodeRulesAlarmOld('\u2068${feed.nodes.where((n) => n.id == alarm.nodeId).firstOrNull?.name ?? alarm.nodeId}\u2069'),
            strings.nodeRulesAlarmOldSub,
          ),
        'could-not-verify' => (strings.nodeRulesAlarmVerify, strings.nodeRulesAlarmVerifySub),
        'lists-ci' => (strings.nodeRulesAlarmCi, strings.nodeRulesAlarmCiSub),
        'expired' => (strings.nodeRulesAlarmExpired, strings.nodeRulesAlarmExpiredSub),
        'snapshot-in-use' => (strings.nodeRulesAlarmSnapshot, strings.nodeRulesAlarmSnapshotSub),
        'manifest-refused' => (strings.nodeRulesAlarmManifest, strings.nodeRulesAlarmManifestSub),
        'file-refused' => (strings.nodeRulesAlarmFile, strings.nodeRulesAlarmFileSub),
        final code => (code, ''),
      };

  static const _grave = {'could-not-verify', 'manifest-refused', 'file-refused', 'expired'};

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final fresh = switch (lists.freshness) {
      'confirmed' => strings.nodeRulesFreshUntilValue(_day(lists.expires)),
      'expired' => strings.nodeRulesFreshExpired,
      _ => strings.nodeRulesFreshUnconfirmed,
    };
    final freshSub = !lists.reference
        ? strings.nodeRulesFreshSinceRestart
        : lists.freshness == 'confirmed'
            ? strings.nodeRulesFreshConfirmed
            : '';
    return NikoDialog(
      title: strings.nodeRulesLists,
      cancelLabel: strings.close,
      onClose: () => feed.openLists(open: false),
      maxWidth: 560,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lists.alarms.isNotEmpty) ...[
            Semantics(
              header: true,
              child: Text(strings.nodeRulesAttention.toUpperCase(), style: NikoType.label.style(colors.ink2)),
            ),
            const SizedBox(height: NikoSpace.s2),
            for (final alarm in lists.alarms) ...[
              NikoBanner(
                icon: NikoIcons.alert,
                title: _alarm(alarm).$1,
                text: _alarm(alarm).$2,
                danger: _grave.contains(alarm.code),
              ),
              const SizedBox(height: NikoSpace.s2),
            ],
            Text(strings.nodeRulesAttentionNote, style: NikoType.bodySm.style(colors.ink2)),
            const SizedBox(height: NikoSpace.s4),
          ],
          NikoTextRow(
            title: strings.nodeRulesVersion,
            sub: lists.version == 0
                ? strings.nodeRulesVersionNone
                : ['${lists.version}', if (lists.issued > 0) strings.nodeRulesVersionBuilt(_day(lists.issued))].join(' · '),
          ),
          if (lists.version != 0) ...[
            NikoTextRow(title: strings.nodeRulesSource, sub: _source(lists.source, strings)),
            NikoTextRow(title: strings.nodeRulesFreshness, sub: [fresh, if (freshSub.isNotEmpty) freshSub].join(' · ')),
          ],
          const SizedBox(height: NikoSpace.s3),
          Semantics(
            header: true,
            child: Text(strings.nodeRulesGithub.toUpperCase(), style: NikoType.label.style(colors.ink2)),
          ),
          NikoInfoRow(title: strings.nodeRulesLastOk, value: lists.lastOk > 0 ? _moment(lists.lastOk) : strings.nodeRulesNever),
          NikoInfoRow(title: strings.nodeRulesLastTry, value: lists.lastTry > 0 ? _moment(lists.lastTry) : strings.nodeRulesNever),
          NikoInfoRow(title: strings.nodeRulesFailures, value: '${lists.failures}'),
          const SizedBox(height: NikoSpace.s2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: NikoTonalButton(
              label: lists.checking ? strings.nodeRulesChecking : strings.nodeRulesCheckNow,
              onPressed: lists.checking || lists.waiting ? null : feed.checkLists,
            ),
          ),
          if (lists.waiting || feed.listsError.isNotEmpty) ...[
            const SizedBox(height: NikoSpace.s2),
            Text(
              lists.waiting ? strings.nodeRulesCheckOffline : feed.listsError,
              style: NikoType.bodySm.style(lists.waiting ? colors.ink2 : colors.danger),
            ),
          ],
          const SizedBox(height: NikoSpace.s4),
        ],
      ),
    );
  }
}
