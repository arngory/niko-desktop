import 'dart:convert';
import 'dart:io';

import '../daemon/daemon.dart';
import 'secret_file.dart';

/// The backup's file: a JSON object with these as its `format` and `version`; another of either is refused.
const backupFormat = 'niko-desktop-backup';
const backupVersion = 1;

/// The largest file an import reads: a backup of thousands of profiles is far smaller.
const backupMaxBytes = 4 * 1024 * 1024;

/// How a carried setting's value is written: a switch's a bool, a number's an int, a text's a String (Daemon.settings).
enum SettingKind { flag, number, text }

/// The settings a backup carries, both ways: written on export, applied on import; nothing else of the settings is.
/// UpdateSettings writes any field it is given and checks each value's own range alone, not whether the user meant
/// it, so only settings of how the traffic is carried and named are here: the DNS and its options, the TUN, IPv6,
/// sniffing, the log, the rule-sets' updates, the DPI bypass.
const carriedSettings = <String, SettingKind>{
  'tunImplementation': SettingKind.number,
  'mtu': SettingKind.number,
  'ipv6Mode': SettingKind.number,
  'remoteDns': SettingKind.text,
  'directDns': SettingKind.text,
  'enableFakeDns': SettingKind.flag,
  'domainStrategyForRemote': SettingKind.text,
  'domainStrategyForDirect': SettingKind.text,
  'domainStrategyForServer': SettingKind.text,
  'dnsOptimisticCache': SettingKind.flag,
  'enableDnsRouting': SettingKind.flag,
  'bypassLanInCore': SettingKind.flag,
  'trafficSniffing': SettingKind.number,
  'resolveDestination': SettingKind.flag,
  'refuseQuicOverStreams': SettingKind.flag,
  'icmpNoLocalReply': SettingKind.flag,
  'logLevel': SettingKind.number,
  'ruleSetUpdateHours': SettingKind.number,
  'dpiDirect': SettingKind.number,
  'dpiDirectPreset': SettingKind.text,
  'dpiDirectCustom': SettingKind.text,
  'connectionTestURL': SettingKind.text,
  'honestConnect': SettingKind.flag,
  'raycontrolDnsttResolver': SettingKind.text,
  'raycontrolMasterDnsResolvers': SettingKind.text,
  'raycontrolAutoSwitch': SettingKind.flag,
  'profileTrafficStatistics': SettingKind.flag,
};

const _sinceApi18 = {'connectionTestURL', 'honestConnect', 'raycontrolDnsttResolver', 'raycontrolMasterDnsResolvers'};

/// The settings never carried, neither written nor applied (named here for the tests and the reader; whatever is
/// not in [carriedSettings] is not carried, these or a field added later): the certificates' checks off; the local
/// proxy's port, login and access from the LAN; the computer's mode and its system proxy; the forwards; the programs
/// (paths of this computer); the ICMP through a raycontrol node, whose nodes are this computer's alone.
const neverCarriedSettings = {
  'globalAllowInsecure',
  'allowAccess',
  'mixedUsername',
  'mixedPassword',
  'mixedPort',
  'serviceMode',
  'systemProxy',
  'forwards',
  'programs',
  'programsMode',
  'icmpThroughNode',
};

bool _fits(SettingKind kind, Object? value) => switch (kind) {
  SettingKind.flag => value is bool,
  SettingKind.number => value is int,
  SettingKind.text => value is String,
};

/// Why a backup was not written or not read. Its words are the window's (NikoStrings.backupProblem): never the
/// file's contents.
enum BackupProblem {
  noDaemon,
  noFolder,
  notFound,
  notFile,
  tooLarge,
  unreadable,
  notJson,
  notBackup,
  newerVersion,
  malformed,
}

class BackupException implements Exception {
  const BackupException(this.problem);

  final BackupProblem problem;

  @override
  String toString() => 'BackupException(${problem.name})';
}

/// What an export wrote and what it left out: raycontrol nodes' groups ([nodes]; another computer takes an invite of
/// its own) and [other] items it could not carry (a profile whose bean is not readable here, a subscription whose
/// address was sealed on another machine, a rule naming a profile that is not in the file).
class BackupWritten {
  const BackupWritten({
    this.path = '',
    this.groups = 0,
    this.subscriptions = 0,
    this.profiles = 0,
    this.rules = 0,
    this.settings = 0,
    this.nodes = 0,
    this.other = 0,
  });

  final String path;
  final int groups;
  final int subscriptions;
  final int profiles;
  final int rules;
  final int settings;
  final int nodes;
  final int other;
}

/// A group of the file: the ungrouped one, one of the user's by its name, or a subscription by its address.
class _GroupEntry {
  const _GroupEntry({required this.name, this.ungrouped = false, this.subscription, this.autoSelect});

  final String name;
  final bool ungrouped;
  final SubscriptionInfo? subscription;
  final bool? autoSelect;
}

class _ProfileEntry {
  const _ProfileEntry(this.group, this.type, this.beanJson);

  final int group;
  final String type;
  final String beanJson;
}

class _RuleEntry {
  const _RuleEntry(this.rule, this.profile);

  /// Its [RuleRow.outbound] is [RuleOutbound]'s; a profile's is [profile], the index of the file's profile.
  final RuleRow rule;
  final int? profile;
}

/// A backup read and checked, not applied: what its import would add, and what it holds. Made by [parseBackup].
class BackupPlan {
  const BackupPlan._(this._groups, this._profiles, this._rules, this.settings, this.skippedSettings);

  final List<_GroupEntry> _groups;
  final List<_ProfileEntry> _profiles;
  final List<_RuleEntry> _rules;

  /// The settings the import applies, by their names: those of [carriedSettings] alone, each of its kind.
  final Map<String, Object> settings;

  /// The settings of the file that are not applied: not carried, or of another kind than the setting's.
  final int skippedSettings;

  int get groups => _groups.where((g) => !g.ungrouped && g.subscription == null).length;
  int get subscriptions => _groups.where((g) => g.subscription != null).length;
  int get profiles => _profiles.length;
  int get rules => _rules.length;

  /// The profiles' beans carry their keys and passwords, a subscription's address often its token.
  bool get containsSecrets => profiles > 0 || subscriptions > 0;
}

/// What an import did: what it added; what was there already ([existing]: a group of the same name took the
/// profiles, the same profile, subscription or rule was not added again); what the daemon refused, by kind, and the
/// settings it refused by name.
class BackupApplied {
  BackupApplied();

  int groups = 0;
  int subscriptions = 0;
  int profiles = 0;
  int rules = 0;
  int settings = 0;
  int existing = 0;
  final refused = <BackupItem, int>{};
  final refusedSettings = <String>[];

  void _refuse(BackupItem item) => refused[item] = (refused[item] ?? 0) + 1;
}

/// The kinds of items an import adds, as the window names what the daemon refused.
enum BackupItem { group, subscription, profile, rule, setting }

String _outboundName(int outbound) => switch (outbound) {
  RuleOutbound.direct => 'direct',
  RuleOutbound.block => 'block',
  _ => 'proxy',
};

/// The backup of what the daemon keeps for the user, as the file's JSON: the user's groups, subscriptions (their
/// addresses and settings; their profiles come with their updates), the profiles' beans, the rules and the settings of
/// [carriedSettings]. Never in it: raycontrol nodes' groups and profiles, and the device keys and invites, which are
/// sealed to this computer.
Future<(Map<String, Object?>, BackupWritten)> buildBackup(Daemon daemon, {DateTime? now}) async {
  final groups = <Map<String, Object?>>[];
  final profiles = <Map<String, Object?>>[];
  final profileIndex = <int, int>{};
  var subscriptions = 0, nodes = 0, other = 0;

  var since19 = false;
  for (final g in await daemon.groups()) {
    since19 = since19 || g.autoSelect != null;
    if (g.nodeId.isNotEmpty) {
      nodes++;
      continue;
    }
    if (g.subscription) {
      final info = g.info;
      if (info == null || info.link.isEmpty) {
        other++;
        continue;
      }
      subscriptions++;
      groups.add({
        'name': g.name,
        'subscription': true,
        if (g.autoSelect ?? false) 'autoSelect': true,
        'info': {
          'link': info.link,
          'autoUpdate': info.autoUpdate,
          'autoUpdateDelay': info.autoUpdateDelay,
          'deduplication': info.deduplication,
          'forceResolve': info.forceResolve,
          'updateWhenConnectedOnly': info.updateWhenConnectedOnly,
          'customUserAgent': info.customUserAgent,
        },
      });
      continue;
    }
    final index = groups.length;
    groups.add({
      'name': g.ungrouped ? '' : g.name,
      'ungrouped': g.ungrouped,
      if (g.autoSelect ?? false) 'autoSelect': true,
    });
    for (final row in await daemon.profiles(groupId: g.id)) {
      try {
        final saved = await daemon.profile(row.id);
        profileIndex[row.id] = profiles.length;
        profiles.add({'groupIndex': index, 'type': saved.row.type, 'beanJson': saved.beanJson});
      } catch (_) {
        // a bean this computer cannot read (sealed elsewhere): left out
        other++;
      }
    }
  }

  final rules = <Map<String, Object?>>[];
  for (final r in await daemon.rules()) {
    final int? target = r.outbound > 0 ? profileIndex[r.outbound] : null;
    if (r.outbound > 0 && target == null) {
      // its profile is a node's, a subscription's or not readable: the rule would mean another thing elsewhere
      other++;
      continue;
    }
    rules.add({
      'name': r.name,
      'enabled': r.enabled,
      'domains': r.domains,
      'ip': r.ip,
      'port': r.port,
      'sourcePort': r.sourcePort,
      'network': r.network,
      'source': r.source,
      'protocol': r.protocol,
      'programs': r.programs,
      'dpiBypass': r.dpiBypass,
      'outbound': target != null ? 'profile' : _outboundName(r.outbound),
      'outboundProfileIndex': ?target,
      'config': r.config,
    });
  }

  final current = await daemon.settings();
  final countsTraffic = (await daemon.nikoInfo()).api >= 22;
  final settings = <String, Object>{
    for (final MapEntry(:key, :value) in carriedSettings.entries)
      // an empty test address is a daemon's that has no such setting: it would be refused
      // and one that does not tell how a group's profile is chosen does not move by itself: its «off» is no choice
      if (_fits(value, current[key]) &&
          !(_sinceApi18.contains(key) && current['connectionTestURL'] == '') &&
          !(key == 'raycontrolAutoSwitch' && !since19) &&
          !(key == 'profileTrafficStatistics' && !countsTraffic))
        key: current[key]!,
  };

  final payload = <String, Object?>{
    'format': backupFormat,
    'version': backupVersion,
    'exportedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
    'groups': groups,
    'profiles': profiles,
    'rules': rules,
    'settings': settings,
  };
  return (
    payload,
    BackupWritten(
      groups: groups.where((g) => g['subscription'] != true && g['ungrouped'] != true).length,
      subscriptions: subscriptions,
      profiles: profiles.length,
      rules: rules.length,
      settings: settings.length,
      nodes: nodes,
      other: other,
    ),
  );
}

Never _malformed() => throw const BackupException(BackupProblem.malformed);

T _as<T>(Object? value) => value is T ? value : _malformed();

T _field<T>(Map<String, Object?> map, String key, T absent) =>
    map.containsKey(key) && map[key] != null ? _as<T>(map[key]) : absent;

List<Object?> _list(Map<String, Object?> map, String key) => _field<List<Object?>>(map, key, const []);

/// Reads a backup's [text] and checks all of it, nothing applied: the plan of its import. Refuses another format, a
/// version other than [backupVersion], and a file whose groups, profiles or rules are not as an export writes them;
/// a setting not carried is skipped and counted. Its errors are [BackupException]s, never with the file's words.
BackupPlan parseBackup(String text) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } catch (_) {
    throw const BackupException(BackupProblem.notJson);
  }
  if (decoded is! Map<String, Object?> || decoded['format'] != backupFormat) {
    throw const BackupException(BackupProblem.notBackup);
  }
  final version = decoded['version'];
  if (version is! int || version < 1) throw const BackupException(BackupProblem.malformed);
  if (version != backupVersion) throw const BackupException(BackupProblem.newerVersion);

  final groups = <_GroupEntry>[
    for (final raw in _list(decoded, 'groups'))
      () {
        final entry = _as<Map<String, Object?>>(raw);
        final name = _field<String>(entry, 'name', '').trim();
        // the choice of the best profile, from 1.73.0's window on: for the groups made anew
        final best = _field<bool>(entry, 'autoSelect', false) ? true : null;
        if (_field<bool>(entry, 'subscription', false)) {
          final info = _field<Map<String, Object?>>(entry, 'info', const {});
          return _GroupEntry(
            name: name,
            autoSelect: best,
            subscription: SubscriptionInfo(
              link: _field<String>(info, 'link', '').trim(),
              autoUpdate: _field<bool>(info, 'autoUpdate', false),
              autoUpdateDelay: _field<int>(info, 'autoUpdateDelay', 0),
              deduplication: _field<bool>(info, 'deduplication', false),
              forceResolve: _field<bool>(info, 'forceResolve', false),
              updateWhenConnectedOnly: _field<bool>(info, 'updateWhenConnectedOnly', false),
              customUserAgent: _field<String>(info, 'customUserAgent', ''),
            ),
          );
        }
        return _GroupEntry(name: name, autoSelect: best, ungrouped: _field<bool>(entry, 'ungrouped', false));
      }(),
  ];

  final profiles = <_ProfileEntry>[
    for (final raw in _list(decoded, 'profiles'))
      () {
        final entry = _as<Map<String, Object?>>(raw);
        final group = _field<int>(entry, 'groupIndex', -1);
        // a profile goes into one of the user's groups of the file, never a subscription's
        if (group < 0 || group >= groups.length || groups[group].subscription != null) _malformed();
        final type = _field<String>(entry, 'type', '').trim();
        final bean = _field<String>(entry, 'beanJson', '');
        if (type.isEmpty || bean.trim().isEmpty) _malformed();
        return _ProfileEntry(group, type, bean);
      }(),
  ];

  final rules = <_RuleEntry>[
    for (final raw in _list(decoded, 'rules'))
      () {
        final entry = _as<Map<String, Object?>>(raw);
        final outbound = entry['outbound'];
        int? profile;
        final int kind;
        switch (outbound) {
          case null || 'proxy' || RuleOutbound.proxy:
            kind = RuleOutbound.proxy;
          case 'direct' || RuleOutbound.direct:
            kind = RuleOutbound.direct;
          case 'block' || RuleOutbound.block:
            kind = RuleOutbound.block;
          // a profile by its place in the file, never by an id of the file's
          case 'profile' || int():
            profile = _field<int>(entry, 'outboundProfileIndex', -1);
            if (profile < 0 || profile >= profiles.length) _malformed();
            kind = RuleOutbound.proxy;
          default:
            _malformed();
        }
        return _RuleEntry(
          RuleRow(
            name: _field<String>(entry, 'name', ''),
            enabled: _field<bool>(entry, 'enabled', true),
            domains: _field<String>(entry, 'domains', ''),
            ip: _field<String>(entry, 'ip', ''),
            port: _field<String>(entry, 'port', ''),
            sourcePort: _field<String>(entry, 'sourcePort', ''),
            network: _field<String>(entry, 'network', ''),
            source: _field<String>(entry, 'source', ''),
            protocol: _field<String>(entry, 'protocol', ''),
            programs: [for (final p in _list(entry, 'programs')) _as<String>(p)],
            dpiBypass: _field<bool>(entry, 'dpiBypass', false),
            outbound: kind,
            config: _field<String>(entry, 'config', ''),
          ),
          profile,
        );
      }(),
  ];

  final settings = <String, Object>{};
  var skipped = 0;
  for (final MapEntry(:key, :value) in _field<Map<String, Object?>>(decoded, 'settings', const {}).entries) {
    final kind = carriedSettings[key];
    if (kind != null && _fits(kind, value)) {
      settings[key] = value!;
    } else {
      skipped++;
    }
  }
  return BackupPlan._(groups, profiles, rules, settings, skipped);
}

/// A bean as one text whatever the order of its keys: the same profile found in a group.
String _canonical(String json) {
  Object? sorted(Object? value) => switch (value) {
    Map() => {for (final key in value.keys.map((k) => '$k').toList()..sort()) key: sorted(value[key])},
    List() => [for (final item in value) sorted(item)],
    _ => value,
  };
  try {
    return jsonEncode(sorted(jsonDecode(json)));
  } catch (_) {
    return json.trim();
  }
}

String _ruleKey(RuleRow r) => jsonEncode([
  r.name,
  r.enabled,
  r.domains,
  r.ip,
  r.port,
  r.sourcePort,
  r.network,
  r.source,
  r.protocol,
  r.programs,
  r.dpiBypass,
  r.outbound,
  r.config,
]);

/// Applies a [plan] to the daemon: adds, never deletes or replaces. Each item goes through the daemon's own call
/// (SaveGroup, SaveProfile, SaveRule, UpdateSettings), which checks it; one it refuses is counted by its kind and the
/// rest go on. Ids are the daemon's: the file's items name each other by their places in it.
///
/// What is there already: the profiles of a group of the user's go into the group of the same name where there is
/// one (the ungrouped ones into the ungrouped group), and a profile of the same type and bean is not added to it
/// again; a subscription of the same address, and a rule the same in all its fields, are not added again. The
/// ungrouped group takes the file's choice of its best profile only while it is empty. The settings are written
/// together, and where the daemon refuses them, one by one.
Future<BackupApplied> applyBackup(Daemon daemon, BackupPlan plan) async {
  final applied = BackupApplied();
  final existingGroups = await daemon.groups();
  final ungrouped = existingGroups.where((g) => g.ungrouped).firstOrNull?.id ?? 0;
  final groupByName = <String, int>{
    for (final g in existingGroups)
      if (!g.ungrouped && !g.subscription && g.nodeId.isEmpty) g.name: g.id,
  };
  final links = <String>{
    for (final g in existingGroups)
      if (g.subscription && (g.info?.link ?? '').isNotEmpty) g.info!.link,
  };
  final existingGroupIds = {for (final g in existingGroups) g.id};

  // the file's group by its place: the daemon's group, or null where it was not made
  final groupIds = <int, int>{};
  for (final (index, entry) in plan._groups.indexed) {
    final subscription = entry.subscription;
    if (subscription != null) {
      if (links.contains(subscription.link)) {
        applied.existing++;
        continue;
      }
      try {
        await daemon.saveGroup(GroupRow(id: 0, name: entry.name, subscription: true, info: subscription, autoSelect: entry.autoSelect));
        links.add(subscription.link);
        applied.subscriptions++;
      } catch (_) {
        applied._refuse(BackupItem.subscription);
      }
      continue;
    }
    if (entry.ungrouped || entry.name.isEmpty) {
      groupIds[index] = ungrouped;
      if ((entry.autoSelect ?? false) && ungrouped != 0) {
        try {
          if ((await daemon.profiles(groupId: ungrouped)).isEmpty) {
            await daemon.saveGroup(GroupRow(id: ungrouped, name: '', ungrouped: true, autoSelect: true));
          }
        } catch (_) {
          applied._refuse(BackupItem.group);
        }
      }
      continue;
    }
    if (groupByName[entry.name] case final id?) {
      groupIds[index] = id;
      continue;
    }
    try {
      final saved = await daemon.saveGroup(GroupRow(id: 0, name: entry.name, autoSelect: entry.autoSelect));
      groupIds[index] = groupByName[entry.name] = saved.id;
      applied.groups++;
    } catch (_) {
      applied._refuse(BackupItem.group);
    }
  }

  // the beans of a group that was there before, to find a profile there already
  final known = <int, Map<String, int>>{};
  Future<Map<String, int>> knownIn(int groupId) async {
    if (known[groupId] case final found?) return found;
    final beans = known[groupId] = <String, int>{};
    if (!existingGroupIds.contains(groupId)) return beans;
    try {
      for (final row in await daemon.profiles(groupId: groupId)) {
        try {
          final saved = await daemon.profile(row.id);
          beans['${saved.row.type}\n${_canonical(saved.beanJson)}'] = row.id;
        } catch (_) {
          // not readable here: not compared
        }
      }
    } catch (_) {
      // the group not listed: everything is added
    }
    return beans;
  }

  final profileIds = <int, int>{};
  for (final (index, entry) in plan._profiles.indexed) {
    final groupId = groupIds[entry.group];
    if (groupId == null) {
      // its group was refused
      applied._refuse(BackupItem.profile);
      continue;
    }
    final beans = await knownIn(groupId);
    final key = '${entry.type}\n${_canonical(entry.beanJson)}';
    if (beans[key] case final id?) {
      profileIds[index] = id;
      applied.existing++;
      continue;
    }
    try {
      final id = await daemon.addProfile(groupId: groupId, type: entry.type, beanJson: entry.beanJson);
      profileIds[index] = beans[key] = id;
      applied.profiles++;
    } catch (_) {
      applied._refuse(BackupItem.profile);
    }
  }

  if (plan._rules.isNotEmpty) {
    final rules = {for (final r in await daemon.rules()) _ruleKey(r)};
    for (final entry in plan._rules) {
      var rule = entry.rule;
      if (entry.profile case final index?) {
        final id = profileIds[index];
        if (id == null) {
          // its profile was refused: the rule would send its traffic elsewhere
          applied._refuse(BackupItem.rule);
          continue;
        }
        rule = rule.copyWith(outbound: id);
      }
      final key = _ruleKey(rule);
      if (rules.contains(key)) {
        applied.existing++;
        continue;
      }
      try {
        await daemon.saveRule(rule);
        rules.add(key);
        applied.rules++;
      } catch (_) {
        applied._refuse(BackupItem.rule);
      }
    }
  }

  if (plan.settings.isNotEmpty) {
    try {
      await daemon.updateSettings(plan.settings);
      applied.settings = plan.settings.length;
    } catch (_) {
      for (final MapEntry(:key, :value) in plan.settings.entries) {
        try {
          await daemon.updateSettings({key: value});
          applied.settings++;
        } catch (_) {
          applied._refuse(BackupItem.setting);
          applied.refusedSettings.add(key);
        }
      }
    }
  }
  return applied;
}

/// Reads a backup file the user named: [path] as pasted (surrounding quotes, a file:// URL and a leading ~/ taken),
/// at most [backupMaxBytes] of it. Its errors are [BackupException]s.
Future<String> readBackupFile(String path, {Map<String, String>? environment}) async {
  var name = path.trim();
  if (name.length >= 2 && (name.startsWith('"') && name.endsWith('"') || name.startsWith("'") && name.endsWith("'"))) {
    name = name.substring(1, name.length - 1).trim();
  }
  if (name.startsWith('file://')) {
    try {
      name = Uri.parse(name).toFilePath();
    } catch (_) {
      throw const BackupException(BackupProblem.notFound);
    }
  }
  final home = (environment ?? Platform.environment)['HOME'] ?? '';
  if (name.startsWith('~/') && home.isNotEmpty) name = '$home${name.substring(1)}';
  if (name.isEmpty) throw const BackupException(BackupProblem.notFound);

  final FileStat stat;
  try {
    stat = await File(name).stat();
  } catch (_) {
    throw const BackupException(BackupProblem.unreadable);
  }
  if (stat.type == FileSystemEntityType.notFound) throw const BackupException(BackupProblem.notFound);
  if (stat.type != FileSystemEntityType.file) throw const BackupException(BackupProblem.notFile);
  if (stat.size > backupMaxBytes) throw const BackupException(BackupProblem.tooLarge);
  final List<int> bytes;
  try {
    final file = await File(name).open();
    try {
      // the size may have grown since: no more than the cap and a byte is read
      bytes = await file.read(backupMaxBytes + 1);
    } finally {
      await file.close();
    }
  } catch (_) {
    throw const BackupException(BackupProblem.unreadable);
  }
  if (bytes.length > backupMaxBytes) throw const BackupException(BackupProblem.tooLarge);
  try {
    return utf8.decode(bytes);
  } on FormatException {
    throw const BackupException(BackupProblem.notJson);
  }
}

/// The backup as the settings screen does it: saved into the user's Downloads (or home) as a new file only its owner
/// reads; read from a path, shown, and applied once the user agrees.
class ConfigBackup {
  ConfigBackup(this._daemon, {required this.saveTo, DateTime Function()? now}) : _now = now ?? DateTime.now;

  /// The daemon while the window is linked to it; null: none.
  final Daemon? Function() _daemon;

  /// Where a backup is saved: the user's Downloads, as the log's files (places.saveDirectory).
  final Directory? Function() saveTo;
  final DateTime Function() _now;

  Daemon get _linked => _daemon() ?? (throw const BackupException(BackupProblem.noDaemon));

  /// Writes the backup: `niko-backup-YYYYMMDD-HHMMSS.json`, mode 0600 on Linux; into [into] where the user chose a
  /// folder, else [saveTo]'s.
  Future<BackupWritten> save({Directory? into}) async {
    final daemon = _linked;
    final directory = into ?? saveTo();
    if (directory == null) throw const BackupException(BackupProblem.noFolder);
    final at = _now();
    final (payload, written) = await buildBackup(daemon, now: at);
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp = '${at.year}${two(at.month)}${two(at.day)}-${two(at.hour)}${two(at.minute)}${two(at.second)}';
    final file = await saveSecretNew(
      directory,
      'niko-backup-$stamp.json',
      utf8.encode('${const JsonEncoder.withIndent('  ').convert(payload)}\n'),
    );
    return BackupWritten(
      path: file.path,
      groups: written.groups,
      subscriptions: written.subscriptions,
      profiles: written.profiles,
      rules: written.rules,
      settings: written.settings,
      nodes: written.nodes,
      other: written.other,
    );
  }

  /// Reads and checks the file at [path]: what its import would do.
  Future<BackupPlan> open(String path) async => parseBackup(await readBackupFile(path));

  Future<BackupApplied> apply(BackupPlan plan) => applyBackup(_linked, plan);
}
