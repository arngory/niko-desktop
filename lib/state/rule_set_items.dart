import '../daemon/daemon.dart';

/// The rule-sets a rule names, as the daemon reads them (D-RULES-03, D-CHECK-06; libcore/nikoconf's RuleSetItems,
/// RuleSetURL): an item of a rule's domains or addresses that starts with `srs:` (a list the daemon downloads and
/// checks) or with `rule-set:` (a remote one by its link; the daemon downloads and checks it too, as `srs:`, where
/// the link is https, and leaves one over http to the core). The prefixes are case-sensitive, the tag the core knows
/// a set by is the item itself.
const srsPrefix = 'srs:';
const remoteRuleSetPrefix = 'rule-set:';

/// An item a rule's lists may hold that names a rule-set: `srs:` or `rule-set:`, whatever its address.
bool isRuleSetItem(String item) => item.startsWith(srsPrefix) || item.startsWith(remoteRuleSetPrefix);

/// The address of an item's list, trimmed (RuleSetURL).
String ruleSetItemUrl(String item) =>
    (item.startsWith(remoteRuleSetPrefix) ? item.substring(remoteRuleSetPrefix.length) : item.substring(srsPrefix.length))
        .trim();

/// The daemon downloads this item and lists it in ListRuleSets: any `srs:` one (one in the clear is listed, never
/// fetched), a `rule-set:` one only over https; a `rule-set:` one over http stays the core's own download, and has no
/// row there (isStoredRuleSet).
bool isStoredRuleSetItem(String item) =>
    item.startsWith(srsPrefix) ||
    item.startsWith(remoteRuleSetPrefix) && ruleSetItemUrl(item).toLowerCase().startsWith('https://');

/// The rule-set items of a rule's domains and addresses, each once, in their order: the lists are split at a new
/// line and at a comma and trimmed, as the daemon splits them (listByLineOrComma).
List<String> ruleSetItems(RuleRow rule) {
  final items = <String>[];
  for (final list in [rule.domains, rule.ip]) {
    for (final line in list.split('\n')) {
      for (final part in line.split(',')) {
        final item = part.trim();
        if (item.isNotEmpty && isRuleSetItem(item) && !items.contains(item)) items.add(item);
      }
    }
  }
  return items;
}

/// Whether the core's matched rule text (RouteTest's rule: `rule_set=<tag>`, `rule_set=[<tag> <tag>]`, among other
/// items) names [item] as a rule-set's tag: the item stands whole, after `=`, `[` or a space and before `]`, a space
/// or the end, never as the prefix or the tail of another tag. An address may hold an `=` itself (a query).
bool ruleTextNamesItem(String ruleText, String item) {
  if (item.isEmpty) return false;
  var at = ruleText.indexOf(item);
  while (at >= 0) {
    final end = at + item.length;
    final before = at == 0 ? ' ' : ruleText[at - 1];
    final after = end >= ruleText.length ? ' ' : ruleText[end];
    if ((before == '=' || before == '[' || before == ' ' || before == '\t') &&
        (after == ']' || after == ' ' || after == '\t' || after == ',')) {
      return true;
    }
    at = ruleText.indexOf(item, at + 1);
  }
  return false;
}
