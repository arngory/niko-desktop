import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fixnum/fixnum.dart';
import 'package:grpc/grpc.dart';
import 'package:grpc/service_api.dart' as api;
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';

import '../gen/daemon/managed_service.pbgrpc.dart';
import '../gen/daemon/started_service.pbgrpc.dart';
import '../gen/experimental/boxdd/desktop_service.pbgrpc.dart';
import '../gen/niko/v1/niko_service.pbgrpc.dart' as niko;
import 'endpoint.dart';

/// What the core is doing (the daemon's ServiceStatus).
enum ServicePhase { idle, starting, started, stopping, fatal }

class ServiceState {
  const ServiceState(this.phase, [this.error = '']);

  final ServicePhase phase;

  /// The core's own words for a start that failed ([ServicePhase.fatal]).
  final String error;
}

/// The traffic of the running service: bytes a second over the last interval, and since the start.
class Traffic {
  const Traffic({required this.up, required this.down, required this.upTotal, required this.downTotal});

  final int up;
  final int down;
  final int upTotal;
  final int downTotal;
}

/// How grave a line of the core's log is (the daemon's LogLevel, in its order).
enum LogSeverity { panic, fatal, error, warn, info, debug, trace }

/// A line of the core's log, as the core wrote it but for the terminal colours.
class LogLine {
  const LogLine(this.level, this.text);

  final LogSeverity level;
  final String text;

  /// It says that something failed.
  bool get failed => switch (level) {
    LogSeverity.panic || LogSeverity.fatal || LogSeverity.error => true,
    _ => false,
  };
}

/// What the log stream brings at a time. [reset]: what was shown before is gone (the first batch, which carries
/// the lines the daemon keeps, and a clearing), and [lines] is all there is.
class LogBatch {
  const LogBatch(this.lines, {this.reset = false});

  final List<LogLine> lines;
  final bool reset;
}

/// A connection the core carries: where to, for which program, by which rule and through what.
class ConnectionInfo {
  const ConnectionInfo({
    required this.id,
    required this.network,
    required this.destination,
    this.domain = '',
    this.protocol = '',
    this.process = '',
    this.rule = '',
    this.outbound = '',
    this.outboundType = '',
    required this.createdAt,
    this.up = 0,
    this.down = 0,
  });

  final String id;

  /// `tcp` or `udp`.
  final String network;

  /// `address:port`, as the core dials it.
  final String destination;

  /// The name, where the program asked by name or the core sniffed it.
  final String domain;

  /// What the core sniffed in the stream: `tls`, `quic`, `http`, `ssh`...
  final String protocol;

  /// The program's file, where the core could tell.
  final String process;
  final String rule;
  final String outbound;
  final String outboundType;
  final DateTime createdAt;

  /// Bytes so far.
  final int up;
  final int down;

  ConnectionInfo moved(int upDelta, int downDelta) => ConnectionInfo(
    id: id,
    network: network,
    destination: destination,
    domain: domain,
    protocol: protocol,
    process: process,
    rule: rule,
    outbound: outbound,
    outboundType: outboundType,
    createdAt: createdAt,
    up: up + upDelta,
    down: down + downDelta,
  );
}

/// A change in the connections: [opened] is set for a new one, the deltas for one that moved bytes.
class ConnectionChange {
  const ConnectionChange.opened(ConnectionInfo this.opened) : id = '', closed = false, upDelta = 0, downDelta = 0;
  const ConnectionChange.moved(this.id, this.upDelta, this.downDelta) : opened = null, closed = false;
  const ConnectionChange.closed(this.id) : opened = null, closed = true, upDelta = 0, downDelta = 0;

  final ConnectionInfo? opened;
  final String id;
  final bool closed;
  final int upDelta;
  final int downDelta;
}

/// What the connections stream brings at a time. [reset]: the first batch, which is every open connection.
class ConnectionBatch {
  const ConnectionBatch(this.changes, {this.reset = false});

  final List<ConnectionChange> changes;
  final bool reset;
}

/// What a report the daemon kept is of: the core's crash, or the memory it ran out of (D-LOG-02).
enum ReportKind { crash, outOfMemory }

/// A report the daemon kept: the core crashed, or ran out of memory.
class ReportEntry {
  const ReportEntry(this.kind, this.name, this.at, {this.read = false});

  final ReportKind kind;

  /// The daemon's name of it, which the other calls take.
  final String name;
  final DateTime at;

  /// Exported or looked at already.
  final bool read;
}

/// A report packed by the daemon to be saved: a zip of what it kept, the core's log with it, never its config.
class ReportArchive {
  const ReportArchive(this.fileName, this.data);

  final String fileName;
  final List<int> data;
}

/// How a NAT maps a host's port, or lets packets in (RFC 4787), as STUN measured it.
enum NatBehaviour { unknown, endpointIndependent, addressDependent, addressAndPortDependent }

/// A step of the STUN test, or its result ([isFinal]): what the network looks like from the core's default way out.
class StunProgress {
  const StunProgress({
    this.externalAddress = '',
    this.latencyMs = 0,
    this.mapping = NatBehaviour.unknown,
    this.filtering = NatBehaviour.unknown,
    this.natTypeSupported = false,
    this.isFinal = false,
    this.error = '',
  });

  /// The address and port the STUN server saw.
  final String externalAddress;
  final int latencyMs;
  final NatBehaviour mapping;
  final NatBehaviour filtering;

  /// The server answers the tests that tell the NAT's behaviour (RFC 5780), not the binding alone.
  final bool natTypeSupported;
  final bool isFinal;
  final String error;
}

/// How a probe of a ping or a trace ended (PingProbe.Outcome): an answer of the destination, none in time, or an
/// error a router (or the node) sent.
enum EchoOutcome { reply, timeout, unreachable, timeExceeded, tooBig }

/// A message of the ping stream: what is pinged, then each probe's outcome as it is known, then the summary.
sealed class PingStep {
  const PingStep();
}

/// What is pinged, before the first probe (PingStart).
class PingStarted extends PingStep {
  const PingStarted({
    required this.address,
    required this.outbound,
    required this.outboundType,
    required this.size,
    required this.ttl,
  });

  /// The address the requests go to: the host, or what the core's DNS answered for it.
  final String address;

  /// The outbound that takes them: its tag and type.
  final String outbound;
  final String outboundType;

  /// The echo's data, in bytes, and the requests' hop limit.
  final int size;
  final int ttl;
}

/// One probe's outcome (PingProbe): [seq] from 1, [from] who answered, the round trip in microseconds.
class PingAnswer extends PingStep {
  const PingAnswer({
    required this.seq,
    required this.outcome,
    this.from = '',
    this.rttUs = 0,
    this.bytes = 0,
    this.code = 0,
    this.mtu = 0,
  });

  final int seq;
  final EchoOutcome outcome;
  final String from;
  final int rttUs;

  /// A reply's ICMP message, in bytes.
  final int bytes;

  /// An error's ICMP code, and for [EchoOutcome.tooBig] the largest packet that passes (0: the router said none).
  final int code;
  final int mtu;
}

/// What a ping came to (PingSummary): the probes sent and answered, the round trips of the replies in microseconds
/// (0 where none came).
class PingSummary extends PingStep {
  const PingSummary({
    required this.sent,
    required this.received,
    this.errors = 0,
    this.minUs = 0,
    this.avgUs = 0,
    this.maxUs = 0,
    this.mdevUs = 0,
  });

  final int sent;
  final int received;

  /// The probes answered with an error: lost too.
  final int errors;
  final int minUs;
  final int avgUs;
  final int maxUs;
  final int mdevUs;

  /// The share of the probes that got no reply, in percent.
  double get loss => sent == 0 ? 100 : 100 * (sent - received) / sent;
}

/// How the profile shows its node, which is a trace's hop 0 (TraceStart.Node).
enum TraceNode { none, sends, routes }

/// How a trace's way ended (TraceSummary.End).
enum TraceEnd { none, destination, unreachable, tooBig, prohibited }

/// A message of the trace stream: what is traced, then each probe's outcome, then the summary with the hops' table.
sealed class TraceStep {
  const TraceStep();
}

/// What is traced, before the first probe (TraceStart).
class TraceStarted extends TraceStep {
  const TraceStarted({
    required this.address,
    required this.outbound,
    required this.outboundType,
    required this.size,
    required this.maxHops,
    required this.cycles,
    required this.node,
  });

  final String address;
  final String outbound;
  final String outboundType;
  final int size;
  final int maxHops;
  final int cycles;
  final TraceNode node;
}

/// A probe's outcome (TraceProbe): [hop] 0 is the node (see [TraceNode]), from 1 the routers after it.
class TraceAnswer extends TraceStep {
  const TraceAnswer({
    required this.hop,
    required this.cycle,
    required this.outcome,
    this.from = '',
    this.rttUs = 0,
    this.code = 0,
    this.mtu = 0,
  });

  final int hop;
  final int cycle;
  final EchoOutcome outcome;
  final String from;
  final int rttUs;
  final int code;
  final int mtu;
}

/// Who answered a hop, and with what (TraceRouter): a router that said two things is there twice.
class TraceRouterRow {
  const TraceRouterRow({
    required this.address,
    required this.answers,
    required this.outcome,
    this.code = 0,
    this.mtu = 0,
  });

  final String address;
  final int answers;
  final EchoOutcome outcome;
  final int code;
  final int mtu;
}

/// A hop of the table (TraceHop): the probes whose outcome is known and those answered, and the answers' round trips
/// in microseconds (0 where none came).
class TraceHopRow {
  const TraceHopRow({
    required this.hop,
    required this.routers,
    required this.sent,
    required this.answered,
    this.lastUs = 0,
    this.avgUs = 0,
    this.bestUs = 0,
    this.worstUs = 0,
  });

  final int hop;

  /// Those who answered, in the order first seen; none for a hop that kept silent (and for the node's own hop 0,
  /// which shows no address).
  final List<TraceRouterRow> routers;
  final int sent;
  final int answered;
  final int lastUs;
  final int avgUs;
  final int bestUs;
  final int worstUs;

  /// The share of the probes that got no answer, in percent.
  double get loss => sent == 0 ? 100 : 100 * (sent - answered.clamp(0, sent)) / sent;
}

/// The trace's table, as the daemon sends it when the run ends (TraceSummary).
class TraceSummary extends TraceStep {
  const TraceSummary({
    required this.hops,
    required this.end,
    required this.sent,
    this.firstLimitReached = false,
  });

  final List<TraceHopRow> hops;
  final TraceEnd end;
  final int sent;

  /// The destination answered the smallest hop limit there is: next to the node, or the node does not pass the limit
  /// on and every destination looks so.
  final bool firstLimitReached;
}

/// The lookup services an exit address may be asked of (NikoService.ExitAddress, libcore/exitlookup): their ids and the
/// names shown (the Android app's, Cloudflare's without its domain: a segment of the choice is narrow).
const exitProviders = [
  ('cloudflare', 'Cloudflare'),
  ('ipinfo', 'ipinfo.io'),
  ('ipwho', 'ipwho.is'),
  ('ipapi-co', 'ipapi.co'),
];

/// What a lookup service saw the running core's traffic come from (NikoService.ExitAddress): the address and, where
/// the service names them, the country (its ISO code, its name) and the city.
class ExitAddress {
  const ExitAddress({required this.provider, required this.ip, this.countryCode = '', this.country = '', this.city = ''});

  final String provider;
  final String ip;
  final String countryCode;
  final String country;
  final String city;
}

/// What Niko's daemon, nikod, is (NikoService.GetInfo).
class NikoInfo {
  const NikoInfo({
    required this.nikoVersion,
    required this.coreVersion,
    required this.storeSchema,
    required this.api,
    this.connection,
    this.private = false,
  });

  final String nikoVersion;
  final String coreVersion;

  /// The schema of the daemon's store; 0: no store yet.
  final int storeSchema;

  /// The version of NikoService: what the window may ask of this daemon.
  final int api;

  /// What the core runs for the caller (Info.connection, 1.69.2), whatever runs or does not; null for a daemon that
  /// does not tell (older than 1.69.2: the field's absence says it, not a number of [api]).
  final Connected? connection;

  /// The daemon runs without a service, with the user's rights: no VPN mode (Info.private).
  final bool private;
}

/// What the core runs for the caller (NikoService's Connection). The selected profile is the one Connect takes by
/// default, not the one connected: a Connect that fails leaves the core as this says, and the selection where it was.
class Connected {
  const Connected({required this.running, this.profileId = 0, this.name = '', this.mode = '', this.honestOff,
      this.autoSelect = false, this.throughId = 0, this.throughName = ''});

  /// The core runs, whoever's it is.
  final bool running;

  /// The caller's profile whose config the core runs (the last Connect that succeeded started it); 0 where the core
  /// does not run, runs a config started without a profile, or is another user's.
  final int profileId;

  /// That profile's name when it was connected: it may be renamed or deleted since.
  final String name;

  /// `proxy` or `vpn`: the mode it was connected in, which the settings' may not be any more.
  final String mode;

  /// With honest connect on in the config that runs: empty where it holds, else why not (Connection.honest_off, API 18);
  /// null where it was off or the daemon does not tell.
  final String? honestOff;

  /// The core chooses the best of the profile's group (Connection.auto_select, API 19): the one it goes through now, 0
  /// and empty where not known.
  final bool autoSelect;
  final int throughId;
  final String throughName;

  /// The profile is the one connected: the core runs it and the daemon names it.
  bool get named => running && profileId != 0;

  ConnectMode? get connectMode => switch (mode) {
    'proxy' => ConnectMode.proxy,
    'vpn' => ConnectMode.vpn,
    _ => null,
  };
}

/// A rule a connection matched on its way (NikoService.RouteTest).
class RouteStep {
  const RouteStep({
    required this.index,
    required this.rule,
    required this.action,
    this.resolved = const [],
    this.note = '',
  });

  final int index;
  final String rule;
  final String action;

  /// A resolve action's addresses.
  final List<String> resolved;

  /// What the action did, or what of it was taken on trust.
  final String note;
}

/// Where a connection would go, and which rule of the running core sent it there (NikoService.RouteTest).
class RouteVerdict {
  const RouteVerdict({
    required this.index,
    required this.rule,
    required this.action,
    required this.outbound,
    this.error = '',
    this.destination = '',
    this.fakeIp = false,
    this.resolved = const [],
    this.notes = const [],
    this.steps = const [],
  });

  /// The rule that decided; -1: none, the final outbound took it.
  final int index;
  final String rule;
  final String action;
  final String outbound;

  /// A lookup the connection cannot do without failed, and it goes nowhere.
  final String error;

  /// The connection as the rules first saw it.
  final String destination;
  final bool fakeIp;

  /// What the core's DNS answered the app's own query through the VPN.
  final List<String> resolved;

  /// What the rules did not see as they would see a real connection.
  final List<String> notes;
  final List<RouteStep> steps;
}

/// What a change of the daemon's store is of (NikoService.Watch).
enum StoreKind { other, profiles, groups, selected, settings, task, rules, ruleSets, nodes, tests, nodeRules, connection, traffic }

/// A change of the daemon's store (NikoService.Watch): what it is of and the ids it touched, added, changed or
/// removed (none: all of that kind). [reset]: the first change, and one after changes were lost: all that is shown is
/// read again.
class StoreChange {
  const StoreChange({required this.revision, this.reset = false, this.kind = StoreKind.other, this.ids = const []});

  /// Grows with each change from the daemon's start; a reset's is the revision then.
  final int revision;
  final bool reset;
  final StoreKind kind;
  final List<int> ids;
}

/// A group of profiles (NikoService.ListGroups).
Future<List<(GroupRow, List<ProfileRow>)>> profilesByGroup(Daemon daemon) async {
  final profiles = await daemon.profiles();
  return [
    for (final group in await daemon.groups())
      if (profiles.where((p) => p.groupId == group.id).toList() case final own when own.isNotEmpty) (group, own),
  ];
}

class GroupRow {
  const GroupRow({
    required this.id,
    required this.name,
    this.ungrouped = false,
    this.subscription = false,
    this.profiles = 0,
    this.info,
    this.nodeId = '',
    this.autoSelect,
    this.frontProxy,
    this.landingProxy,
  });

  final int id;

  /// The profiles every connection of the group goes through, before its own server and after it: their ids, 0 for none;
  /// null with a daemon before API 24, and where a save leaves them as they are.
  final int? frontProxy;
  final int? landingProxy;

  /// Connect takes the whole group, and the core the quickest of its profiles; null with a daemon before API 19, and
  /// where a save leaves it as it is.
  final bool? autoSelect;

  /// A raycontrol node's group: its id; its profiles are the node's subscription's. Empty for none.
  final String nodeId;

  /// Empty for the ungrouped group, which the window names itself.
  final String name;

  /// The default group: an import with no group goes there.
  final bool ungrouped;
  final bool subscription;
  final int profiles;

  /// A subscription's group's: what its updates said; null for a group of the user's.
  final SubscriptionInfo? info;
}

/// What a subscription's updates said, and whether one runs now (NikoService's Subscription, D-SUB-01…03).
class SubscriptionInfo {
  const SubscriptionInfo({
    this.link = '',
    this.used = 0,
    this.total = 0,
    this.expire = 0,
    this.lastUpdated = 0,
    this.announce = '',
    this.updating = false,
    this.deduplication = false,
    this.forceResolve = false,
    this.updateWhenConnectedOnly = false,
    this.customUserAgent = '',
    this.autoUpdate = false,
    this.autoUpdateDelay = 0,
  });

  /// Where the profiles come from; empty where its address was sealed on another machine.
  final String link;

  /// Its settings, as the user set them (NikoService's Subscription): one profile of each server; the servers' names
  /// resolved at each update; the timed update waits for a connection; the User-Agent asked with (empty: the app's);
  /// the timed update, every [autoUpdateDelay] minutes.
  final bool deduplication;
  final bool forceResolve;
  final bool updateWhenConnectedOnly;
  final String customUserAgent;
  final bool autoUpdate;
  final int autoUpdateDelay;

  /// The traffic used and allowed, in bytes; 0: the provider did not say.
  final int used;
  final int total;

  /// The expiry and the last update, in unix seconds; 0: none.
  final int expire;
  final int lastUpdated;

  /// What the provider announced.
  final String announce;
  final bool updating;
}

/// The result of a task of the daemon's (NikoService's TaskProgress, done): its line for the user, or its code and
/// words where it failed; the group a subscription's task made or updated, the profiles it added.
class TaskResult {
  const TaskResult({
    this.code = 0,
    this.error = '',
    this.line = '',
    this.groupId = 0,
    this.ids = const [],
    this.nodeId = '',
    this.pin,
  });

  /// The gRPC code: 0 done.
  final int code;
  final String error;
  final String line;
  final int groupId;
  final List<int> ids;

  /// The raycontrol node the task imported or updated; empty for none.
  final String nodeId;

  /// An invite's import that needs its PIN (D-ADD-06): asked of the user, and the import done again with it.
  final PinNeeded? pin;

  bool get ok => code == 0;
}

/// An invite asks for its PIN (NikoService's PinNeeded): the node's host, the tries left (-1: not known yet), whether
/// the one sent was wrong.
class PinNeeded {
  const PinNeeded({required this.host, this.left = -1, this.wrong = false});

  final String host;
  final int left;
  final bool wrong;
}

/// What a raycontrol node's invite or device package names (NikoService's NodePreview, D-ADD-06, -07).
class NodePreview {
  const NodePreview({
    this.invite = false,
    this.host = '',
    this.dnsName = '',
    this.pinRequired = false,
    this.expires = 0,
    this.replaces = false,
    this.knownHost = '',
  });

  /// An invite, which registers this computer; else a device package.
  final bool invite;
  final String host;
  final String dnsName;
  final bool pinRequired;

  /// When the invite expires, unix seconds; 0 for none.
  final int expires;

  /// A node kept already: its device key is replaced; [knownHost] its host where the new one is another.
  final bool replaces;
  final String knownHost;
}

/// A raycontrol node as its card shows it (NikoService's Node, D-NODE-01…07, D-MAIN-13); never its keys.
class NodeRow {
  const NodeRow({
    required this.id,
    required this.host,
    required this.name,
    this.note = '',
    this.groupId = 0,
    this.profiles = 0,
    this.dnsName = '',
    this.subscription = false,
    this.updated = 0,
    this.expires = 0,
    this.nextUpdate = 0,
    this.refused = false,
    this.failed = 0,
    this.error = '',
    this.traffic,
    this.minVersion = '',
    this.refusedVersion = false,
    this.clockSkew = 0,
    this.updating = false,
    this.unreadable = false,
    this.admin = false,
    this.provenOnly = false,
    this.lan,
  });

  final String id;
  final String host;

  /// This computer is an admin of the node: [Daemon.nodeAdmin] reaches its remote API.
  final bool admin;

  /// Its naive takes proven phones only (app-attest-v1): refused to a computer, which proves nothing.
  final bool provenOnly;

  /// The user's devices on it (API 26); null where it offers no such network and the user never chose.
  final NodeLan? lan;

  /// Its admin's name for it, else «raycontrol · host»; what its owner tells its users.
  final String name;
  final String note;
  final int groupId;
  final int profiles;
  final String dnsName;

  /// The device has the node's subscription, signed by its ed25519 and ML-DSA-65 keys.
  final bool subscription;

  /// The last subscription and until when it holds, the next update: unix seconds, 0 for none.
  final int updated;
  final int expires;
  final int nextUpdate;

  /// The node refused this device: a new invite is needed.
  final bool refused;

  /// Updates failed in a row, and the last one's words.
  final int failed;
  final String error;
  final NodeTraffic? traffic;

  /// The node's minimum version of Niko; [refusedVersion]: no profiles for this one.
  final String minVersion;
  final bool refusedVersion;

  /// The node's clock minus this one's, seconds.
  final int clockSkew;
  final bool updating;

  /// Its keys were sealed elsewhere: to be imported again.
  final bool unreadable;
}

/// The user's devices on a node (NikoService's NodeLan, raycontrol lan-v1).
class NodeLan {
  const NodeLan({
    this.offered = false,
    this.show = false,
    this.listed = false,
    this.ready = false,
    this.relayMbps = 0,
    this.devices = const [],
    this.restartNeeded = false,
  });

  /// The node's administrator allows it for the user.
  final bool offered;

  /// The user shows this computer; [listed]: the node has it on the list.
  final bool show;
  final bool listed;

  /// The profile the network runs on is there.
  final bool ready;

  /// The ceiling of what goes through the node; 0: nothing does.
  final int relayMbps;

  /// The user's other devices.
  final List<LanDevice> devices;

  /// The running core still has the network as it was before the last change: the daemon could not start it again yet.
  final bool restartNeeded;
}

/// A network the user trusts, by the key the daemon knows it by (NikoService's HomeNetwork, API 28).
class HomeNetwork {
  const HomeNetwork({required this.key, required this.name});

  final String key;
  final String name;
}

/// The networks where the user's devices link to each other directly, and the one this computer is in.
class HomeNetworks {
  const HomeNetworks({this.trusted = const [], this.interface = '', this.router = '', this.key = '', this.active = false});

  final List<HomeNetwork> trusted;

  /// The network now: its interface, empty for none, and its router's address.
  final String interface;
  final String router;

  /// Its key; empty where it cannot be told from another and so not trusted.
  final String key;

  /// The running core looks for the user's devices there.
  final bool active;
}

class LanDevice {
  const LanDevice({required this.name, this.host = '', this.address = ''});

  final String name;

  /// Where it answers, by name and by address.
  final String host;
  final String address;
}

/// The node's refusal of a call ([code] is Connect's, [message] the node's words), or a call whose answer was [lost]: it
/// was sent, and may have taken effect.
class AdminError implements Exception {
  const AdminError({this.code = '', this.message = '', this.lost = false});

  final String code;
  final String message;
  final bool lost;

  /// A method the node does not have (an older raycontrol).
  bool get unimplemented => code == 'unimplemented' || code == 'http_404';

  @override
  String toString() => message.isEmpty ? code : message;
}

/// The daemon went, or its time ran out, under a call that changes the node: the daemon may have sent it, as with an
/// answer the node's own link lost. A read is only a failure. A status the daemon gave has its details, an empty list at
/// least; package:grpc's own errors have null, and a connection that broke under the call is its `unknown`. The daemon's
/// own `unavailable` is a request that never went out: it tells a lost answer by [AdminError.lost].
bool adminCallLost(String method, GrpcError error) {
  if (method.startsWith('Get') || method.startsWith('List')) return false;
  return switch (error.code) {
    StatusCode.deadlineExceeded || StatusCode.cancelled => true,
    StatusCode.unavailable || StatusCode.unknown => error.details == null,
    _ => false,
  };
}

/// What a node's subscription enforces on this computer (rules-v1, NikoService.GetNodeRules): its rules in the order
/// they act, the lists they stand on, and what the last update brought. [rules] is empty for a node that sets none.
class NodeRulesInfo {
  const NodeRulesInfo({
    required this.nodeId,
    this.rules = const [],
    this.lists = const RuleListsInfo(),
    this.news,
    this.restartNeeded = false,
  });

  final String nodeId;
  final List<NodeRuleRow> rules;
  final RuleListsInfo lists;
  final NodeRulesNote? news;

  /// The core runs this node's profile with other rules than these.
  final bool restartNeeded;
}

/// One rule of a node's: a set and what is done with it. The daemon's words as they are ([action], [state], [reason],
/// [setKind]): one the window does not know is shown as written.
class NodeRuleRow {
  const NodeRuleRow({
    required this.set,
    required this.action,
    this.fallback = '',
    this.state = 'ok',
    this.reason = '',
    this.setKind = '',
    this.setCountry = '',
    this.setNames = const [],
    this.own,
    this.relayWay = '',
    this.relayCountry = '',
  });

  final String set;

  /// block, node, direct or relay; [fallback] is the relay's: none or node.
  final String action;
  final String fallback;

  /// Of a relay's rule: entry (it leads to the relay from this computer), proof (the relay takes proven phones alone) or
  /// none (the relay is not used from here); empty with a daemon before API 25, which uses none.
  final String relayWay;

  /// The relay's country, empty when not known.
  final String relayCountry;

  /// The rule leads to its relay; the fallback is for where the relay does not take a connection.
  bool get relayed => action == 'relay' && relayWay == 'entry';

  /// ok, waiting, not-found or dropped, and why where it is not ok.
  final String state;
  final String reason;
  final String setKind;
  final String setCountry;
  final List<String> setNames;

  /// What the node's own set holds; null for a set of the lists, or an own one not here yet.
  final OwnSetSize? own;

  /// The set is the node's own («own:acme»), not one of the lists.
  bool get isOwn => set.startsWith('own:');

  /// Not in force, and it will not be by waiting.
  bool get dropped => state == 'dropped' || state == 'not-found';
}

/// A node's own set's size: its names, its subnets and the shares (0…1) of the IPv4 and IPv6 space they cover.
class OwnSetSize {
  const OwnSetSize({this.names = 0, this.subnets = 0, this.ipv4 = 0, this.ipv6 = 0});

  final int names;
  final int subnets;
  final double ipv4;
  final double ipv6;
}

/// The signed lists the nodes' rules stand on, one state for all of the user's nodes. The times are unix seconds, 0 for
/// none.
class RuleListsInfo {
  const RuleListsInfo({
    this.version = 0,
    this.issued = 0,
    this.source = '',
    this.freshness = '',
    this.expires = 0,
    this.reference = false,
    this.lastOk = 0,
    this.lastTry = 0,
    this.failures = 0,
    this.checking = false,
    this.waiting = false,
    this.alarms = const [],
  });

  /// The version in use (0: none yet), when it was built and where it came from: node, github or snapshot.
  final int version;
  final int issued;
  final String source;

  /// confirmed (until [expires]), unconfirmed or expired.
  final String freshness;
  final int expires;

  /// GitHub's time is known since this computer started.
  final bool reference;

  /// The check against GitHub.
  final int lastOk;
  final int lastTry;
  final int failures;
  final bool checking;

  /// No core of the user's runs: a check waits for a connection.
  final bool waiting;
  final List<RuleListsAlarm> alarms;
}

/// Something about the lists the user should know, by the daemon's code; [nodeId] for one about a node.
class RuleListsAlarm {
  const RuleListsAlarm(this.code, {this.nodeId = ''});

  final String code;
  final String nodeId;
}

/// The rules an update brought new or changed, the direct ones first: said once, by [id].
class NodeRulesNote {
  const NodeRulesNote({required this.id, this.rules = const [], this.direct = false});

  final int id;
  final List<NodeRuleRow> rules;

  /// One of them lets its set go past the node: its services see the user's own address.
  final bool direct;
}

/// A node's traffic: used of the limit, since and until the reset (unix seconds, 0: none); used up, or near it.
class NodeTraffic {
  const NodeTraffic({this.used = 0, this.limit = 0, this.since = 0, this.reset = 0, this.exhausted = false, this.nearLimit = false});

  final int used;
  final int limit;
  final int since;
  final int reset;
  final bool exhausted;
  final bool nearLimit;
}

/// A profile as a list shows it, without its bean (NikoService.ListProfiles).
class ProfileRow {
  const ProfileRow({
    required this.id,
    required this.groupId,
    required this.order,
    required this.type,
    required this.name,
    required this.address,
    this.test,
    this.up = 0,
    this.down = 0,
  });

  final int id;
  final int groupId;
  final int order;

  /// The app's name of the bean's type: `naive`, `hysteria`, `vmess` (VLESS too)...
  final String type;
  final String name;
  final String address;

  /// Its last test (NikoService.TestProfiles, D-MAIN-12); null: never tested.
  final ProfileTest? test;

  /// The bytes that went through it, until they are forgotten (API 22).
  final int up;
  final int down;
}

/// How a profile's test went (NikoService's ProfileTest.Status, the app's ProxyEntity.status).
enum TestStatus { untested, available, unreachable, failed }

/// A profile's test (NikoService's ProfileTest, D-MAIN-08, -12): the time it answered in, or why it did not.
class ProfileTest {
  const ProfileTest({required this.id, required this.status, this.pingMs = 0, this.error = '', this.url = false});

  final int id;
  final TestStatus status;

  /// The time, ms, when [status] is available: of the connection (TCP ping), of the answer (URL test).
  final int pingMs;

  /// Why, when unreachable or failed: the daemon's words ("timeout", "refused", "domain not found"…).
  final String error;

  /// A URL test's, not a TCP ping's.
  final bool url;

  bool get available => status == TestStatus.available;
}

/// A step of a node's check (NikoService.CheckNode).
sealed class NodeCheckStep {
  const NodeCheckStep();
}

/// Why the size of datagrams was not measured.
enum UdpMiss { measured, notOpened, busy, spent }

/// The way to the node itself, around the TUN.
class NodeWay extends NodeCheckStep {
  const NodeWay({this.carrier = '', this.udp = false, this.udpMtu = 0, this.udpMiss = UdpMiss.measured, this.error = ''});

  /// "udp" or "tcp": what opened the node's port; empty: no answer came.
  final String carrier;

  /// The node echoes datagrams: the largest that came back is [udpMtu], 0: none.
  final bool udp;
  final int udpMtu;
  final UdpMiss udpMiss;

  /// Why nothing was sent.
  final String error;
}

/// Why a profile was not measured: the connection uses its Yggdrasil key; the node measures for another request.
enum ChannelSkip { none, keyInUse, nodeBusy }

/// The channel through one of the node's profiles.
class NodeChannel extends NodeCheckStep {
  const NodeChannel({
    required this.profileId,
    this.skipped = ChannelSkip.none,
    this.atNode = false,
    this.tcpOk = false,
    this.kbps = 0,
    this.firstByteMs = 0,
    this.stalledAt = -1,
    this.error = '',
    this.udp = false,
    this.udpOk = false,
    this.udpLossPct = 0,
    this.udpRttMs = 0,
  });

  final int profileId;

  final ChannelSkip skipped;

  /// Measured at the node, not at the services outside.
  final bool atNode;
  final bool tcpOk;
  final int kbps;
  final int firstByteMs;

  /// The bytes after which the download stalled; -1: it did not.
  final int stalledAt;
  final String error;

  /// UDP was asked for.
  final bool udp;
  final bool udpOk;
  final double udpLossPct;
  final double udpRttMs;
}

/// What an input is (NikoService.Recognize): a raycontrol node's invite or package is a [node], which comes with the
/// nodes.
enum ImportKind { nothing, profiles, subscription, node }

/// How the computer's traffic reaches the core (D-NAV-02): the local proxy; or the TUN, which the core opens only with
/// the daemon's privileges.
enum ConnectMode { proxy, vpn }

/// What an import of an input would add: the profiles as rows without ids, or a subscription's link.
/// A file picked to import whole (D-ADD-09): its name, which says what it is (a .zip), and its bytes.
class ImportFile {
  const ImportFile(this.name, this.bytes);

  final String name;
  final List<int> bytes;
}

class ImportPreview {
  const ImportPreview({this.kind = ImportKind.nothing, this.profiles = const [], this.subscription = '', this.node});

  final ImportKind kind;
  final List<ProfileRow> profiles;
  final String subscription;

  /// A node's invite or package: what it names.
  final NodePreview? node;
}

/// Where a rule sends what it matches (RuleEntity.outbound): the proxy, directly, blocked; a profile's id above 0.
abstract final class RuleOutbound {
  static const proxy = 0;
  static const direct = -1;
  static const block = -2;
}

/// A route rule (NikoService's Rule, D-RULES-01): what it matches, all its fields together, and where that goes. The
/// lists are text as the app's editor takes them, items by lines or commas.
class RuleRow {
  const RuleRow({
    this.id = 0,
    this.name = '',
    this.order = 0,
    this.enabled = true,
    this.domains = '',
    this.ip = '',
    this.port = '',
    this.sourcePort = '',
    this.network = '',
    this.source = '',
    this.protocol = '',
    this.outbound = RuleOutbound.proxy,
    this.programs = const [],
    this.dpiBypass = false,
    this.config = '',
    this.packages = 0,
  });

  /// 0 for a rule not saved yet.
  final int id;
  final String name;

  /// Its place: the daemon's, changed by moving it.
  final int order;
  final bool enabled;
  final String domains;
  final String ip;
  final String port;
  final String sourcePort;

  /// Empty (both), `tcp` or `udp`.
  final String network;
  final String source;
  final String protocol;

  /// [RuleOutbound]'s, or a profile's id.
  final int outbound;

  /// A computer's programs: a process's name or its full path.
  final List<String> programs;

  /// «Обход DPI»: the settings' strategy on this rule where it goes directly.
  final bool dpiBypass;

  /// Its own JSON, merged over it; empty for none.
  final String config;

  /// How many of the phone's apps it names (read only).
  final int packages;

  RuleRow copyWith({
    String? name,
    bool? enabled,
    String? domains,
    String? ip,
    String? port,
    String? sourcePort,
    String? network,
    String? source,
    String? protocol,
    int? outbound,
    List<String>? programs,
    bool? dpiBypass,
    String? config,
  }) =>
      RuleRow(
        id: id,
        name: name ?? this.name,
        order: order,
        enabled: enabled ?? this.enabled,
        domains: domains ?? this.domains,
        ip: ip ?? this.ip,
        port: port ?? this.port,
        sourcePort: sourcePort ?? this.sourcePort,
        network: network ?? this.network,
        source: source ?? this.source,
        protocol: protocol ?? this.protocol,
        outbound: outbound ?? this.outbound,
        programs: programs ?? this.programs,
        dpiBypass: dpiBypass ?? this.dpiBypass,
        config: config ?? this.config,
        packages: packages,
      );
}

/// What applying a preset added (NikoService.ApplyPreset): its rules, and the rule-sets they name, to download.
class PresetApplied {
  const PresetApplied({this.rules = const [], this.ruleSets = const []});

  final List<RuleRow> rules;
  final List<String> ruleSets;
}

/// A rule-set the daemon downloads, as a rule names it (NikoService's RuleSet, BG-09).
class RuleSetRow {
  const RuleSetRow({
    required this.item,
    required this.url,
    this.fetchable = true,
    this.enabled = false,
    this.downloaded = false,
    this.size = 0,
    this.updated = 0,
    this.kinds = 0,
    this.error = '',
    this.updating = false,
    this.pending = false,
    this.waiting = false,
  });

  /// As the rules have it: `srs:` or `rule-set:` and its address (a remote one is downloaded and checked by the
  /// daemon too, as `srs:`; one over http is not listed at all, the core's own).
  final String item;
  final String url;

  /// Over https: one in the clear is never fetched.
  final bool fetchable;

  /// Named by a rule that is on.
  final bool enabled;
  final bool downloaded;
  final int size;

  /// When its file was fetched, unix seconds; 0: never.
  final int updated;

  /// What it holds: 1 domains, 2 addresses, 3 both; 0 not known.
  final int kinds;

  /// Its last download's error; empty for none.
  final String error;
  final bool updating;

  /// A newer version is here that the running core does not take yet, kept beside the file in use until the next
  /// Connect (D-RULES-03; RuleSet.pending): the other fields are of the file in use.
  final bool pending;

  /// An enabled rule's list that is not here and is not fetched now: the daemon fetches through its user's own
  /// running core alone, and none runs; it is fetched once that user connects (D-RULES-03; RuleSet.waiting).
  final bool waiting;
}

/// The rule-sets and how often they are fetched again (NikoService.ListRuleSets).
class RuleSetStatus {
  const RuleSetStatus({this.ruleSets = const [], this.updateHours = 24});

  final List<RuleSetRow> ruleSets;
  final int updateHours;
}

/// A profile with its bean (NikoService.GetProfile): what it takes to put it back after a deletion.
class SavedProfile {
  const SavedProfile({required this.row, required this.beanJson});

  final ProfileRow row;
  final String beanJson;
}

/// The daemon as the window uses it. One implementation talks gRPC ([GrpcDaemon]); tests put a server behind it.
/// Whose the service is: its status, its start and its stop are its owner's alone.
enum ServiceOwner { me, nobody, other }

abstract interface class Daemon {
  /// The daemon's version: the first call, which also says whether it is there at all.
  Future<String> version();

  /// Whose the service is; a daemon of the window's own is the window's.
  Future<ServiceOwner> owner();

  /// Makes this user the owner of a service that has none, as a new installation's.
  Future<void> claim();

  /// Makes this user the owner in another's place, whose connection ends.
  Future<void> takeOver();

  /// The service's state now, then every change. Ends or fails when the daemon goes away.
  Stream<ServiceState> serviceStatus();

  /// The traffic every [interval] while the service runs.
  Stream<Traffic> traffic(Duration interval);

  /// When the running service started.
  Future<DateTime> startedAt();

  /// Starts the core with a ready JSON config (D-MAIN-04).
  Future<void> start(String config);

  /// Stops it (D-MAIN-04). [whileConnecting]: a Connect is on its way; the daemon's lifecycle lock is the Connect's
  /// until its start has ended (NikoService.Connect), so the stop waits for it and the call has the Connect's own time.
  Future<void> stop({bool whileConnecting = false});

  /// The core's log: what the daemon keeps of it, then every new line (D-LOG-01).
  Stream<LogBatch> logs();

  /// Empties the daemon's log, for every window that reads it (D-LOG-01).
  Future<void> clearLogs();

  /// The open connections, then their changes; the traffic every [interval]. Fails at once when the core is not
  /// running, and ends when it stops (D-CONN-01).
  Stream<ConnectionBatch> connections(Duration interval);

  Future<void> closeConnection(String id);

  Future<void> closeAllConnections();

  /// The reports of crashes and of the memory run out, newest first (D-LOG-02).
  Future<List<ReportEntry>> reports();

  /// The report as an archive: the core's log in it, the config the core ran left out (it holds the keys).
  Future<ReportArchive> exportReport(ReportEntry report);

  Future<void> markReportRead(ReportEntry report);

  /// The STUN test through the core's default outbound (`host:port`, empty: the daemon's own server): its steps, the
  /// last [StunProgress.isFinal]. Fails at once when the core is not running.
  Stream<StunProgress> stunTest(String server);

  /// ICMP echo through the connected profile (NikoService.Ping), with no TUN and no privileges: the start, each probe's
  /// outcome as it comes, the summary. [count] 0: the daemon's own (4). The daemon refuses with the codes the proto
  /// lists (a [GrpcError]); the run ends with its stream, and cancelling the subscription closes the call.
  Stream<PingStep> ping(String host, {int count = 0});

  /// The way beyond the node, hop by hop (NikoService.Trace): the start, each probe's outcome, the summary with the
  /// hops' table. One trace runs at a time (ABORTED for a second one); otherwise as [ping].
  Stream<TraceStep> trace(String host);

  /// The running core's connection test (NikoService.TestConnection, API 16, D-MAIN-18): the settings' test URL
  /// through the profile's exit, its time in milliseconds as the profiles' URL test counts it. The daemon refuses with
  /// the codes the proto lists (a [GrpcError]): no core, another user's, the request failed.
  Future<int> testConnection();

  /// Which address a lookup service ([exitProviders]) sees the running core's traffic come from (NikoService.
  /// ExitAddress, API 16, D-MAIN-03/14). The service learns the node's address: asked only on the user's word.
  Future<ExitAddress> exitAddress(String provider);

  /// What Niko's daemon is (nikod's NikoService). Fails with UNIMPLEMENTED against the core's daemon alone.
  Future<NikoInfo> nikoInfo();

  /// Which rule of the running core a connection to [host]:[port] would match and where it would go; nothing is
  /// connected (D-CHECK-03…05). [inbound] empty: the TUN's; [resolve] lets the core's DNS be asked, as an app's query
  /// would. Fails when the core is not running, and for the daemon's owner alone outside development mode.
  Future<RouteVerdict> routeTest(
    String host,
    int port, {
    String network = 'tcp',
    String inbound = '',
    bool resolve = false,
  });

  /// What changes in the daemon's store: a reset first, then each change (NikoService.Watch). Ends or fails when the
  /// daemon goes away; fails with UNIMPLEMENTED against a daemon without the store.
  Stream<StoreChange> storeChanges();

  /// The profiles of a group ([groupId] 0: of all), in the list's order.
  Future<List<ProfileRow>> profiles({int groupId = 0});

  /// The groups, in their order (NikoService.ListGroups).
  Future<List<GroupRow>> groups();

  /// Saves a group (NikoService.SaveGroup): a new one ([GroupRow.id] 0) of the user's own, or of a subscription with
  /// its address and settings ([GroupRow.info]), which is not updated by the saving; or the name and settings of one.
  /// The group as saved. Fails with INVALID_ARGUMENT for an address that is no http(s) URL or an interval under 15
  /// minutes, FAILED_PRECONDITION for a group of the other type.
  Future<GroupRow> saveGroup(GroupRow group);

  /// Deletes a group and its profiles (NikoService.DeleteGroup); not the ungrouped one (FAILED_PRECONDITION).
  Future<void> deleteGroup(int id);

  /// Forgets the traffic of a group's profiles (NikoService.ClearTraffic, API 22).
  Future<void> clearTraffic(int groupId);

  /// The selected profile's id; 0: none (NikoService.GetSelected).
  Future<int> selected();

  /// Selects a profile, or none with 0 (NikoService.Select): what the window connects with, D-MAIN-07.
  Future<void> select(int profileId);

  /// What an input is and what its import would add; nothing is written (NikoService.Recognize).
  Future<ImportPreview> recognize(String text);

  /// What a file's import would add, read as the app reads a file: a .zip entry by entry, a WireGuard .conf, a Clash
  /// config, JSON, links (NikoService.Recognize with the file); nothing is written.
  Future<ImportPreview> recognizeFile(ImportFile file);

  /// A profile with its bean (NikoService.GetProfile).
  Future<SavedProfile> profile(int id);

  /// A new profile at the end of its group, from its type and bean (NikoService.SaveProfile): its id.
  Future<int> addProfile({required int groupId, required String type, required String beanJson});

  /// A profile's new bean, of the type it has, kept where the profile is (NikoService.SaveProfile with its id). The
  /// daemon reads the bean strictly: INVALID_ARGUMENT, with its words, for a field the type has not, a value of another
  /// type or another type than the profile's; NOT_FOUND for a profile deleted meanwhile.
  Future<void> saveProfile(int id, {required String type, required String beanJson});

  /// Deletes the profiles of those ids (NikoService.DeleteProfiles).
  Future<void> deleteProfiles(List<int> ids);

  /// The link to share a profile by, as the app writes it (NikoService.ShareProfile, D-PROFILE-07).
  Future<String> shareLink(int id);

  /// The core's config of a profile, as JSON (NikoService.ExportConfig, API 23). It holds the profile's credentials.
  Future<String> exportConfig(int id);

  /// Starts the core with a stored profile ([profileId] 0: the selected one) in a [mode] (null: the settings'), its
  /// config built by the daemon for this computer with its settings (NikoService.Connect, D-MAIN-04). Fails with the
  /// daemon's code: no profile selected, a plugin's profile, a service another user owns, a config the core refuses or
  /// cannot start (a TUN without the daemon's privileges). It takes up to [GrpcDaemon.connectDeadline] and the
  /// daemon does not end it on its caller's word: a window that gives up goes on to [stop], which waits for it.
  Future<void> connect(int profileId, {ConnectMode? mode});

  /// The computer's settings (NikoService.GetSettings), by the app's names, which are the JSON names of the fields of
  /// NikoService's Settings (`mixedPort`): a switch's a bool, a number's an int, a text's a String.
  Future<Map<String, Object>> settings();

  /// Sets these of the settings, by the same names, the others as they were (NikoService.UpdateSettings): the settings
  /// then. Fails with INVALID_ARGUMENT, and the daemon's words for it, where a value is not one the setting may have.
  Future<Map<String, Object>> updateSettings(Map<String, Object> values);

  /// Puts profiles into a group before one of its profiles, or at its end with [before] 0 (NikoService.MoveProfiles).
  Future<void> moveProfiles(List<int> ids, {required int groupId, int before = 0});

  /// Imports the share links in [text] into a group ([groupId] 0: the ungrouped one), D-ADD-03, -04: the ids of the
  /// profiles added. Fails with the daemon's code and words where it imported nothing: no link it reads, or a
  /// node's invite, whose import comes later.
  Future<List<int>> importLinks(String text, {int groupId = 0});

  /// Imports a file's profiles as [recognizeFile] reads them into a group ([groupId] 0: the ungrouped one), D-ADD-09:
  /// the ids of the profiles added; fails as [importLinks] does.
  Future<List<int>> importFile(ImportFile file, {int groupId = 0});

  /// Imports a subscription's link (NikoService.Import, D-SUB-01): the daemon makes a group of the subscription and
  /// updates it. The result names the group, there also where its first update failed (the result's code and words).
  Future<TaskResult> importSubscription(String text);

  /// Updates a subscription's group (NikoService.Refresh, D-SUB-03): what the update did, or why it failed.
  Future<TaskResult> refreshSubscription(int groupId);

  /// Tests profiles without a connection (NikoService.TestProfiles, D-MAIN-08, D-PROFILE-06): a group's, or those of
  /// [ids]; a TCP ping, or a URL test ([url], the daemon's owner's alone). Each profile's result as it comes; a test
  /// that failed or ran out of time ends with its error. Cancelling the subscription stops the test: what was tested
  /// is kept with the profiles.
  Stream<ProfileTest> testProfiles({int groupId = 0, List<int> ids = const [], bool url = false});

  /// The raycontrol nodes (NikoService.ListNodes).
  Future<List<NodeRow>> nodes();

  /// Imports a node's invite or device package (D-ADD-06): its result, with [TaskResult.pin] where the invite needs
  /// its PIN, given again as [pin].
  Future<TaskResult> importNode(String text, {String pin = ''});

  /// Updates a node's subscription (D-NODE-02).
  Future<TaskResult> refreshNode(String id);

  /// Checks the channel to a node (NikoService.CheckNode, API 21): the way to it, then through each of its profiles. It
  /// ends with the stream.
  Stream<NodeCheckStep> checkNode(String id);

  /// Removes a node with its group and key (D-NODE-07).
  Future<void> deleteNode(String id);

  /// Shows this computer to the user's other devices on a node, or hides it (NikoService.ShowOnNodeLan, API 26).
  Future<void> showOnNodeLan(String id, {required bool show});

  /// The trusted networks and the one now (NikoService.GetHomeNetworks, API 28); [trustNetwork] takes the one this
  /// computer is in or gives a trusted one another name.
  Future<HomeNetworks> homeNetworks();
  Future<void> trustNetwork(HomeNetwork network);
  Future<void> forgetNetwork(String key);

  /// The rules a node's subscription enforces here (NikoService.GetNodeRules, API 17).
  Future<NodeRulesInfo> nodeRules(String id);

  /// A call of a node's admin mode (NikoService.NodeAdminCall, API 17): [method] of the daemon's list with its request,
  /// in the protobuf JSON mapping. Sent once. The node's refusal, or a lost answer, is thrown as an [AdminError]; the
  /// daemon's own is the call's, as with any other.
  Future<Map<String, Object?>> nodeAdmin(String id, String method, [Map<String, Object?> body = const {}]);

  /// Checks the nodes' lists against GitHub now, through the user's own running core (API 17): it returns once the
  /// check has begun.
  Future<void> checkNodeRules();

  /// The route rules, in the order the config takes them (NikoService.ListRules, D-RULES-01).
  Future<List<RuleRow>> rules();

  /// Saves a rule: a new one ([RuleRow.id] 0) at the end, or the one of its id where it is (NikoService.SaveRule): the
  /// rule as saved. Fails with INVALID_ARGUMENT, and the daemon's words, for what a rule may not be.
  Future<RuleRow> saveRule(RuleRow rule);

  Future<void> deleteRules(List<int> ids);

  /// Puts rules before another one, or at the end with [before] 0 (NikoService.MoveRules).
  Future<void> moveRules(List<int> ids, {int before = 0});

  /// The Russian preset's rules in place of its earlier ones (NikoService.ApplyPreset, D-RULES-05), named in the
  /// window's language.
  Future<PresetApplied> applyRussiaPreset({required String blockedName, required String directName});

  /// The rule-sets the rules name (NikoService.ListRuleSets, D-RULES-03).
  Future<RuleSetStatus> ruleSets();

  /// Downloads rule-sets: those of [items], or the enabled rules'; each only where it is missing or stale, unless
  /// [force] (NikoService.UpdateRuleSets): what the task did, or why it failed. Through the caller's own running core
  /// alone: with none it is refused with FAILED_PRECONDITION, thrown, before anything is asked (D-RULES-03).
  Future<TaskResult> updateRuleSets({List<String> items = const [], bool force = false});

  /// The window's own newer release for a copy of [kind] at the version [installed], null for none
  /// (NikoService.CheckUpdate, API 20).
  /// [throughCore]: through the running core alone, never from this computer's own address.
  Future<UpdateFound?> checkUpdate(UpdateKind kind, String installed, {bool throughCore = false});

  /// Its file: how much has come, then, checked against the release's signature, its bytes in order
  /// (NikoService.FetchUpdate). Whole once as many came as [UpdateFound.size].
  Stream<UpdatePart> fetchUpdate(UpdateKind kind, String installed, String version);

  /// Has the service run the window's installer at [path], on Windows (DesktopService.InstallUpdate).
  Future<InstallOutcome> installUpdate(String path);

  /// Tells the daemon which locale to use for its own messages (DesktopService.SetLocale).
  Future<void> setLocale(String locale);

  Future<void> close();
}

/// How this copy of the window was installed: which of a release's files updates it.
enum UpdateKind { setup, portable, deb }

/// A release newer than the window (NikoService.Update): its version, the file for this copy and its size.
class UpdateFound {
  const UpdateFound({required this.version, required this.file, required this.size});

  final String version;
  final String file;
  final int size;
}

/// Of an update's download: how much of it has come, or [data], the checked file's next bytes.
class UpdatePart {
  const UpdatePart(this.done, [this.data = const []]);

  final int done;
  final List<int> data;
}

/// What the service did with an installer: started it, or refused one of another publisher, or one that is not newer.
enum InstallOutcome { started, anotherSigner, notNewer }

/// A failure of a call as a sentence for the screen: the daemon's own message where it gave one.
String daemonError(Object error) {
  if (error is GrpcError) {
    final message = error.message ?? '';
    if (error.code == StatusCode.unavailable) return message.isEmpty ? 'daemon unavailable' : message;
    return message.isEmpty ? error.codeName : message;
  }
  return error.toString();
}

class GrpcDaemon implements Daemon {
  GrpcDaemon(this._channel)
    : _desktop = DesktopServiceClient(_channel),
      _started = StartedServiceClient(_channel),
      _managed = ManagedServiceClient(_channel),
      _niko = niko.NikoServiceClient(_channel);

  /// A daemon's socket on Linux (lib/daemon/release.dart).
  factory GrpcDaemon.socket(String path) => GrpcDaemon(socketChannel(path));

  static ClientChannel socketChannel(String path) => ClientChannel(
    InternetAddress(path, type: InternetAddressType.unix),
    options: const ChannelOptions(credentials: ChannelCredentials.insecure(), connectTimeout: Duration(seconds: 3)),
  );

  /// The development link: plain TCP to 127.0.0.1, which [DevEndpoint] alone can name.
  factory GrpcDaemon.dev(DevEndpoint endpoint) => GrpcDaemon(
    ClientChannel(
      DevEndpoint.host,
      port: endpoint.port,
      options: const ChannelOptions(credentials: ChannelCredentials.insecure(), connectTimeout: Duration(seconds: 3)),
    ),
  );

  // a channel over TCP or a socket, or over the worker's connector (lib/daemon/release.dart)
  final api.ClientChannel _channel;
  final DesktopServiceClient _desktop;
  final StartedServiceClient _started;
  final ManagedServiceClient _managed;
  final niko.NikoServiceClient _niko;

  static final _short = CallOptions(timeout: const Duration(seconds: 5));
  // a start downloads rule sets and opens a TUN: the daemon answers when the core is up or has failed
  static final _long = CallOptions(timeout: const Duration(seconds: 90));

  /// Connect's own deadline: above the most the daemon's Connect takes. nikod bounds its own start by 90 s
  /// (`startTime`) and the start that brings the former profile back after a failed one by 2 minutes (`restoreTime`),
  /// and builds the config twice, the slipstream trial and clients in between taking seconds (libcore/nikoservice,
  /// connected.go:57-64, slipstream.go:102-114); nikoctl's `connectWhole` covers those with 4 minutes
  /// (cmd/nikoctl/endpoint.go:257). The window gives a minute more, for a Connect of another caller that holds the
  /// daemon's lock before this one (connected.go:112). Not [_long]'s 90 s: that is the start alone.
  static const connectDeadline = Duration(minutes: 5);
  static final _connect = CallOptions(timeout: connectDeadline);

  // a subscription's update: a provider has two minutes to answer
  static final _tasks = CallOptions(timeout: const Duration(minutes: 3));

  // the profiles' test: the daemon's own limit is 10 minutes
  static final _tests = CallOptions(timeout: const Duration(minutes: 11));

  // the daemon ends the check itself after 15 minutes
  static final _checks = CallOptions(timeout: const Duration(minutes: 16));

  // the rule-sets' update: two minutes a list, one after another (an hour holds 30 slow ones); the daemon goes on
  // without the window
  static final _ruleSetTasks = CallOptions(timeout: const Duration(hours: 1));

  @override
  Future<String> version() async => (await _desktop.getDaemonInfo(Empty(), options: _short)).version;

  @override
  Future<ServiceOwner> owner() async => switch ((await _desktop.getDaemonInfo(Empty(), options: _short)).ownership) {
    DaemonOwnership.DAEMON_OWNERSHIP_AVAILABLE => ServiceOwner.nobody,
    DaemonOwnership.DAEMON_OWNERSHIP_OTHER => ServiceOwner.other,
    _ => ServiceOwner.me,
  };

  @override
  Future<void> claim() async => _desktop.claimService(Empty(), options: _short);

  // the other user's core is stopped first
  @override
  Future<void> takeOver() async => _desktop.takeOverService(Empty(), options: _long);

  @override
  Stream<ServiceState> serviceStatus() => _started
      .subscribeServiceStatus(Empty())
      .map(
        (status) => ServiceState(switch (status.status) {
          ServiceStatus_Type.STARTING => ServicePhase.starting,
          ServiceStatus_Type.STARTED => ServicePhase.started,
          ServiceStatus_Type.STOPPING => ServicePhase.stopping,
          ServiceStatus_Type.FATAL => ServicePhase.fatal,
          _ => ServicePhase.idle,
        }, status.errorMessage),
      );

  @override
  Stream<Traffic> traffic(Duration interval) {
    // the interval is a Go duration: nanoseconds. The rates are bytes per interval
    final request = SubscribeStatusRequest(interval: Int64(interval.inMicroseconds) * 1000);
    final perSecond = Duration.microsecondsPerSecond / interval.inMicroseconds;
    return _started
        .subscribeStatus(request)
        .map(
          (status) => Traffic(
            up: (status.uplink.toInt() * perSecond).round(),
            down: (status.downlink.toInt() * perSecond).round(),
            upTotal: status.uplinkTotal.toInt(),
            downTotal: status.downlinkTotal.toInt(),
          ),
        );
  }

  @override
  Future<DateTime> startedAt() async =>
      DateTime.fromMillisecondsSinceEpoch((await _started.getStartedAt(Empty(), options: _short)).startedAt.toInt());

  @override
  Future<void> start(String config) =>
      _desktop.startService(StartServiceRequest(configContent: config), options: _long);

  @override
  Future<void> stop({bool whileConnecting = false}) =>
      _managed.stopService(Empty(), options: whileConnecting ? _connect : _long);

  @override
  Stream<LogBatch> logs() => _started
      .subscribeLog(Empty())
      .map(
        (batch) => LogBatch([
          for (final message in batch.messages)
            LogLine(
              LogSeverity.values[message.level.value.clamp(0, LogSeverity.values.length - 1)],
              plainLogText(message.message),
            ),
        ], reset: batch.reset),
      );

  @override
  Future<void> clearLogs() => _started.clearLogs(Empty(), options: _short);

  @override
  Stream<ConnectionBatch> connections(Duration interval) {
    final request = SubscribeConnectionsRequest(interval: Int64(interval.inMicroseconds) * 1000);
    return _started
        .subscribeConnections(request)
        .map(
          (batch) => ConnectionBatch([
            for (final event in batch.events)
              switch (event.type) {
                ConnectionEventType.CONNECTION_EVENT_NEW when event.hasConnection() => ConnectionChange.opened(
                  _connection(event.connection),
                ),
                ConnectionEventType.CONNECTION_EVENT_UPDATE => ConnectionChange.moved(
                  event.id,
                  event.uplinkDelta.toInt(),
                  event.downlinkDelta.toInt(),
                ),
                ConnectionEventType.CONNECTION_EVENT_CLOSED => ConnectionChange.closed(event.id),
                // a new connection without its description says nothing to show
                _ => ConnectionChange.closed(event.id),
              },
          ], reset: batch.reset),
        );
  }

  static ConnectionInfo _connection(Connection connection) => ConnectionInfo(
    id: connection.id,
    network: connection.network,
    destination: connection.destination,
    domain: connection.domain,
    protocol: connection.protocol,
    process: connection.hasProcessInfo() ? connection.processInfo.processPath : '',
    rule: connection.rule,
    outbound: connection.outbound,
    outboundType: connection.outboundType,
    createdAt: DateTime.fromMillisecondsSinceEpoch(connection.createdAt.toInt()),
    up: connection.uplinkTotal.toInt(),
    down: connection.downlinkTotal.toInt(),
  );

  @override
  Future<void> closeConnection(String id) => _started.closeConnection(CloseConnectionRequest(id: id), options: _short);

  @override
  Future<void> closeAllConnections() => _started.closeAllConnections(Empty(), options: _short);

  @override
  Future<List<ReportEntry>> reports() async {
    final crashes = await _desktop.listCrashReports(Empty(), options: _short);
    final memory = await _desktop.listOOMReports(Empty(), options: _short);
    return [
      for (final report in crashes.reports)
        ReportEntry(
          ReportKind.crash,
          report.name,
          DateTime.fromMillisecondsSinceEpoch(report.crashedAt.toInt()),
          read: report.isRead,
        ),
      for (final report in memory.reports)
        ReportEntry(
          ReportKind.outOfMemory,
          report.name,
          DateTime.fromMillisecondsSinceEpoch(report.recordedAt.toInt()),
          read: report.isRead,
        ),
    ]..sort((a, b) => b.at.compareTo(a.at));
  }

  @override
  Future<ReportArchive> exportReport(ReportEntry report) async {
    final archive = switch (report.kind) {
      ReportKind.crash => await _desktop.exportCrashReport(
        CrashReportExportRequest(name: report.name, withLog: true, withConfiguration: false),
        options: _long,
      ),
      ReportKind.outOfMemory => await _desktop.exportOOMReport(
        OOMReportExportRequest(name: report.name, withLog: true, withConfiguration: false),
        options: _long,
      ),
    };
    return ReportArchive(archive.fileName, archive.data);
  }

  @override
  Future<void> markReportRead(ReportEntry report) => switch (report.kind) {
    ReportKind.crash => _desktop.markCrashReportRead(CrashReportRequest(name: report.name), options: _short),
    ReportKind.outOfMemory => _desktop.markOOMReportRead(OOMReportRequest(name: report.name), options: _short),
  };

  @override
  Stream<StunProgress> stunTest(String server) => _started
      .startSTUNTest(STUNTestRequest(server: server))
      .map(
        (progress) => StunProgress(
          externalAddress: progress.externalAddr,
          latencyMs: progress.latencyMs,
          mapping: natMapping(progress.natMapping),
          filtering: natFiltering(progress.natFiltering),
          natTypeSupported: progress.natTypeSupported,
          isFinal: progress.isFinal,
          error: progress.error,
        ),
      );

  /// The core's numbers (common/stun): the mapping keeps 1 reserved, the filtering does not.
  static NatBehaviour natMapping(int value) => switch (value) {
    2 => NatBehaviour.endpointIndependent,
    3 => NatBehaviour.addressDependent,
    4 => NatBehaviour.addressAndPortDependent,
    _ => NatBehaviour.unknown,
  };

  static NatBehaviour natFiltering(int value) => switch (value) {
    1 => NatBehaviour.endpointIndependent,
    2 => NatBehaviour.addressDependent,
    3 => NatBehaviour.addressAndPortDependent,
    _ => NatBehaviour.unknown,
  };

  @override
  Stream<PingStep> ping(String host, {int count = 0}) =>
      _niko.ping(niko.PingRequest(host: host, count: count)).map(_pingStep);

  static PingStep _pingStep(niko.PingReply reply) {
    if (reply.hasStart()) {
      return PingStarted(
        address: reply.start.address,
        outbound: reply.start.outbound,
        outboundType: reply.start.outboundType,
        size: reply.start.size,
        ttl: reply.start.ttl,
      );
    }
    if (reply.hasProbe()) {
      return PingAnswer(
        seq: reply.probe.seq,
        outcome: echoOutcome(reply.probe.outcome),
        from: reply.probe.from,
        rttUs: reply.probe.rttUs.toInt(),
        bytes: reply.probe.bytes,
        code: reply.probe.code,
        mtu: reply.probe.mtu,
      );
    }
    if (reply.hasSummary()) {
      return PingSummary(
        sent: reply.summary.sent,
        received: reply.summary.received,
        errors: reply.summary.errors,
        minUs: reply.summary.rttMinUs.toInt(),
        avgUs: reply.summary.rttAvgUs.toInt(),
        maxUs: reply.summary.rttMaxUs.toInt(),
        mdevUs: reply.summary.rttMdevUs.toInt(),
      );
    }
    throw const FormatException('an empty message of the ping');
  }

  @override
  Stream<TraceStep> trace(String host) => _niko.trace(niko.TraceRequest(host: host)).map(_traceStep);

  @override
  Future<int> testConnection() async => (await _niko.testConnection(niko.Empty())).pingMs;

  @override
  Future<ExitAddress> exitAddress(String provider) async {
    final reply = await _niko.exitAddress(niko.ExitAddressRequest(provider: provider));
    return ExitAddress(
      provider: reply.provider,
      ip: reply.ip,
      countryCode: reply.countryCode,
      country: reply.country,
      city: reply.city,
    );
  }

  static TraceStep _traceStep(niko.TraceReply reply) {
    if (reply.hasStart()) {
      return TraceStarted(
        address: reply.start.address,
        outbound: reply.start.outbound,
        outboundType: reply.start.outboundType,
        size: reply.start.size,
        maxHops: reply.start.maxHops,
        cycles: reply.start.cycles,
        node: switch (reply.start.node) {
          niko.TraceStart_Node.NODE_SENDS => TraceNode.sends,
          niko.TraceStart_Node.NODE_ROUTES => TraceNode.routes,
          _ => TraceNode.none,
        },
      );
    }
    if (reply.hasProbe()) {
      return TraceAnswer(
        hop: reply.probe.hop,
        cycle: reply.probe.cycle,
        outcome: echoOutcome(reply.probe.outcome),
        from: reply.probe.from,
        rttUs: reply.probe.rttUs.toInt(),
        code: reply.probe.code,
        mtu: reply.probe.mtu,
      );
    }
    if (reply.hasSummary()) {
      return TraceSummary(
        hops: [
          for (final hop in reply.summary.hops)
            TraceHopRow(
              hop: hop.hop,
              routers: [
                for (final router in hop.routers)
                  TraceRouterRow(
                    address: router.address,
                    answers: router.answers,
                    outcome: echoOutcome(router.outcome),
                    code: router.code,
                    mtu: router.mtu,
                  ),
              ],
              sent: hop.sent,
              answered: hop.answered,
              lastUs: hop.lastUs.toInt(),
              avgUs: hop.avgUs.toInt(),
              bestUs: hop.bestUs.toInt(),
              worstUs: hop.worstUs.toInt(),
            ),
        ],
        end: switch (reply.summary.end) {
          niko.TraceSummary_End.END_DESTINATION => TraceEnd.destination,
          niko.TraceSummary_End.END_UNREACHABLE => TraceEnd.unreachable,
          niko.TraceSummary_End.END_TOO_BIG => TraceEnd.tooBig,
          niko.TraceSummary_End.END_PROHIBITED => TraceEnd.prohibited,
          _ => TraceEnd.none,
        },
        sent: reply.summary.sent,
        firstLimitReached: reply.summary.firstLimitReached,
      );
    }
    throw const FormatException('an empty message of the trace');
  }

  /// A probe's outcome as the daemon numbers it; what it does not say counts as no answer.
  static EchoOutcome echoOutcome(niko.PingProbe_Outcome value) => switch (value) {
    niko.PingProbe_Outcome.REPLY => EchoOutcome.reply,
    niko.PingProbe_Outcome.UNREACHABLE => EchoOutcome.unreachable,
    niko.PingProbe_Outcome.TIME_EXCEEDED => EchoOutcome.timeExceeded,
    niko.PingProbe_Outcome.TOO_BIG => EchoOutcome.tooBig,
    _ => EchoOutcome.timeout,
  };

  @override
  Future<NikoInfo> nikoInfo() async {
    final info = await _niko.getInfo(niko.GetInfoRequest(), options: _short);
    final through = info.connection.throughId;
    var throughName = '';
    if (through != Int64.ZERO) {
      try {
        throughName = (await _niko.getProfile(niko.ProfileId(id: through), options: _short)).name;
      } on GrpcError {
        // deleted since: its number is shown
      }
    }
    return NikoInfo(
      nikoVersion: info.nikoVersion,
      coreVersion: info.coreVersion,
      storeSchema: info.storeSchema,
      api: info.api,
      private: info.private,
      connection: info.hasConnection()
          ? Connected(
              running: info.connection.running,
              profileId: info.connection.profileId.toInt(),
              name: info.connection.name,
              mode: info.connection.mode,
              honestOff: info.connection.hasHonestOff() ? info.connection.honestOff : null,
              autoSelect: info.connection.autoSelect,
              throughId: through.toInt(),
              throughName: throughName,
            )
          : null,
    );
  }

  // a resolve asks the core's DNS: its rules' servers, up to the tester's own 20 s
  static final _routeTest = CallOptions(timeout: const Duration(seconds: 25));

  @override
  Future<RouteVerdict> routeTest(
    String host,
    int port, {
    String network = 'tcp',
    String inbound = '',
    bool resolve = false,
  }) async {
    final r = await _niko.routeTest(
      niko.RouteTestRequest(host: host, port: port, network: network, inbound: inbound, resolve: resolve),
      options: _routeTest,
    );
    return RouteVerdict(
      index: r.index,
      rule: r.rule,
      action: r.action,
      outbound: r.outbound,
      error: r.error,
      destination: r.destination,
      fakeIp: r.fakeIp,
      resolved: List.unmodifiable(r.resolved),
      notes: List.unmodifiable(r.notes),
      steps: List.unmodifiable(
        r.steps.map(
          (s) => RouteStep(
            index: s.index,
            rule: s.rule,
            action: s.action,
            resolved: List.unmodifiable(s.resolved),
            note: s.note,
          ),
        ),
      ),
    );
  }

  @override
  Stream<StoreChange> storeChanges() => _niko
      .watch(niko.WatchRequest())
      .map(
        (change) => StoreChange(
          revision: change.revision.toInt(),
          reset: change.reset,
          kind: switch (change.kind) {
            niko.Change_Kind.PROFILES => StoreKind.profiles,
            niko.Change_Kind.GROUPS => StoreKind.groups,
            niko.Change_Kind.SELECTED => StoreKind.selected,
            niko.Change_Kind.SETTINGS => StoreKind.settings,
            niko.Change_Kind.TASK => StoreKind.task,
            niko.Change_Kind.RULES => StoreKind.rules,
            niko.Change_Kind.RULE_SETS => StoreKind.ruleSets,
            niko.Change_Kind.NODES => StoreKind.nodes,
            niko.Change_Kind.TESTS => StoreKind.tests,
            niko.Change_Kind.NODE_RULES => StoreKind.nodeRules,
            niko.Change_Kind.CONNECTION => StoreKind.connection,
            niko.Change_Kind.TRAFFIC => StoreKind.traffic,
            _ => StoreKind.other,
          },
          ids: List.unmodifiable(change.ids.map((id) => id.toInt())),
        ),
      );

  @override
  Future<List<ProfileRow>> profiles({int groupId = 0}) async {
    final list = await _niko.listProfiles(niko.ListProfilesRequest(groupId: Int64(groupId)), options: _short);
    return List.unmodifiable(
      list.profiles.map(
        (p) => ProfileRow(
          id: p.id.toInt(),
          groupId: p.groupId.toInt(),
          order: p.order.toInt(),
          type: p.type,
          name: p.name,
          address: p.address,
          test: p.hasTest() ? _test(p.test) : null,
          up: p.up.toInt(),
          down: p.down.toInt(),
        ),
      ),
    );
  }

  static ProfileTest _test(niko.ProfileTest t) => ProfileTest(
        id: t.id.toInt(),
        status: switch (t.status) {
          niko.ProfileTest_Status.AVAILABLE => TestStatus.available,
          niko.ProfileTest_Status.UNREACHABLE => TestStatus.unreachable,
          niko.ProfileTest_Status.FAILED => TestStatus.failed,
          _ => TestStatus.untested,
        },
        pingMs: t.pingMs,
        error: t.error,
        url: t.mode == niko.TestRequest_Mode.URL_TEST,
      );

  // no async* below: its subscription's cancel waits for the next step, and the daemon would go on with this one

  @override
  Stream<ProfileTest> testProfiles({int groupId = 0, List<int> ids = const [], bool url = false}) {
    final request = niko.TestRequest(
      mode: url ? niko.TestRequest_Mode.URL_TEST : niko.TestRequest_Mode.TCP_PING,
      groupId: Int64(groupId),
      ids: ids.map(Int64.new),
    );
    // each profile's result as it comes, then the task's: a failed one is the stream's error
    return _niko.testProfiles(request, options: _tests).transform(
          StreamTransformer.fromHandlers(
            handleData: (progress, sink) {
              if (progress.hasTest()) sink.add(_test(progress.test));
              if (progress.done && progress.code != StatusCode.ok) {
                sink
                  ..addError(GrpcError.custom(progress.code, progress.error))
                  ..close();
              }
            },
          ),
        );
  }

  @override
  Stream<NodeCheckStep> checkNode(String id) => _niko
      .checkNode(niko.NodeId(id: id), options: _checks)
      .where((step) => step.hasWay() || step.hasChannel())
      .map((step) => step.hasWay() ? _nodeWay(step.way) : _nodeChannel(step.channel));

  static NodeWay _nodeWay(niko.NodeWay way) => NodeWay(
        carrier: way.carrier,
        udp: way.udp,
        udpMtu: way.udpMtu,
        udpMiss: switch (way.udpMiss) {
          niko.NodeWay_UdpMiss.NOT_OPENED => UdpMiss.notOpened,
          niko.NodeWay_UdpMiss.BUSY => UdpMiss.busy,
          niko.NodeWay_UdpMiss.SPENT => UdpMiss.spent,
          _ => UdpMiss.measured,
        },
        error: way.error,
      );

  static NodeChannel _nodeChannel(niko.NodeChannel c) => NodeChannel(
        profileId: c.profileId.toInt(),
        skipped: switch (c.skipped) {
          niko.NodeChannel_Skip.KEY_IN_USE => ChannelSkip.keyInUse,
          niko.NodeChannel_Skip.NODE_BUSY => ChannelSkip.nodeBusy,
          _ => ChannelSkip.none,
        },
        atNode: c.atNode,
        tcpOk: c.tcpOk,
        kbps: c.kbps.toInt(),
        firstByteMs: c.firstByteMs,
        stalledAt: c.stalledAt.toInt(),
        error: c.error,
        udp: c.udp,
        udpOk: c.udpOk,
        udpLossPct: c.udpLossPct,
        udpRttMs: c.udpRttMs,
      );

  static GroupRow _group(niko.Group g) => GroupRow(
        id: g.id.toInt(),
        name: g.name,
        ungrouped: g.ungrouped,
        subscription: g.type == niko.Group_Type.SUBSCRIPTION,
        profiles: g.profiles,
        nodeId: g.nodeId,
        autoSelect: g.hasAutoSelect() ? g.autoSelect : null,
        frontProxy: g.hasFrontProxy() ? g.frontProxy.toInt() : null,
        landingProxy: g.hasLandingProxy() ? g.landingProxy.toInt() : null,
        info: g.type != niko.Group_Type.SUBSCRIPTION
            ? null
            : SubscriptionInfo(
                link: g.subscription.link,
                used: g.subscription.used.toInt(),
                total: g.subscription.total.toInt(),
                expire: g.subscription.expire.toInt(),
                lastUpdated: g.subscription.lastUpdated.toInt(),
                announce: g.subscription.announce,
                updating: g.subscription.updating,
                deduplication: g.subscription.deduplication,
                forceResolve: g.subscription.forceResolve,
                updateWhenConnectedOnly: g.subscription.updateWhenConnectedOnly,
                customUserAgent: g.subscription.customUserAgent,
                autoUpdate: g.subscription.autoUpdate,
                autoUpdateDelay: g.subscription.autoUpdateDelay,
              ),
      );

  @override
  Future<List<GroupRow>> groups() async {
    final list = await _niko.listGroups(niko.Empty(), options: _short);
    return List.unmodifiable(list.groups.map(_group));
  }

  @override
  Future<GroupRow> saveGroup(GroupRow group) async {
    final info = group.info;
    return _group(
      await _niko.saveGroup(
        niko.Group(
          id: Int64(group.id),
          name: group.name,
          type: group.subscription ? niko.Group_Type.SUBSCRIPTION : niko.Group_Type.BASIC,
          autoSelect: group.autoSelect,
          frontProxy: group.frontProxy == null ? null : Int64(group.frontProxy!),
          landingProxy: group.landingProxy == null ? null : Int64(group.landingProxy!),
          subscription: !group.subscription || info == null
              ? null
              : niko.Subscription(
                  link: info.link,
                  deduplication: info.deduplication,
                  forceResolve: info.forceResolve,
                  updateWhenConnectedOnly: info.updateWhenConnectedOnly,
                  customUserAgent: info.customUserAgent,
                  autoUpdate: info.autoUpdate,
                  autoUpdateDelay: info.autoUpdateDelay,
                ),
        ),
        options: _short,
      ),
    );
  }

  @override
  Future<void> deleteGroup(int id) => _niko.deleteGroup(niko.GroupId(id: Int64(id)), options: _short);

  @override
  Future<void> clearTraffic(int groupId) =>
      _niko.clearTraffic(niko.GroupId(id: Int64(groupId)), options: _short);

  @override
  Future<int> selected() async => (await _niko.getSelected(niko.Empty(), options: _short)).id.toInt();

  @override
  Future<void> select(int profileId) => _niko.select(niko.ProfileId(id: Int64(profileId)), options: _short);

  ProfileRow _row(niko.Profile p) => ProfileRow(
        id: p.id.toInt(),
        groupId: p.groupId.toInt(),
        order: p.order.toInt(),
        type: p.type,
        name: p.name,
        address: p.address,
        test: p.hasTest() ? _test(p.test) : null,
        up: p.up.toInt(),
        down: p.down.toInt(),
      );

  @override
  Future<ImportPreview> recognize(String text) => _recognize(niko.ImportInput(text: text));

  @override
  Future<ImportPreview> recognizeFile(ImportFile file) =>
      _recognize(niko.ImportInput(file: file.bytes, fileName: file.name));

  Future<ImportPreview> _recognize(niko.ImportInput input) async {
    final preview = await _niko.recognize(input, options: _short);
    return ImportPreview(
      kind: switch (preview.kind) {
        niko.ImportPreview_Kind.PROFILES => ImportKind.profiles,
        niko.ImportPreview_Kind.SUBSCRIPTION => ImportKind.subscription,
        niko.ImportPreview_Kind.NODE => ImportKind.node,
        _ => ImportKind.nothing,
      },
      profiles: List.unmodifiable(preview.profiles.map(_row)),
      subscription: preview.subscription,
      node: !preview.hasNode()
          ? null
          : NodePreview(
              invite: preview.node.invite,
              host: preview.node.host,
              dnsName: preview.node.dnsName,
              pinRequired: preview.node.pinRequired,
              expires: preview.node.expires.toInt(),
              replaces: preview.node.replaces,
              knownHost: preview.node.knownHost,
            ),
    );
  }

  @override
  Future<SavedProfile> profile(int id) async {
    final p = await _niko.getProfile(niko.ProfileId(id: Int64(id)), options: _short);
    return SavedProfile(row: _row(p), beanJson: p.beanJson);
  }

  @override
  Future<int> addProfile({required int groupId, required String type, required String beanJson}) async =>
      (await _niko.saveProfile(niko.Profile(groupId: Int64(groupId), type: type, beanJson: beanJson), options: _short))
          .id
          .toInt();

  @override
  Future<void> saveProfile(int id, {required String type, required String beanJson}) =>
      _niko.saveProfile(niko.Profile(id: Int64(id), type: type, beanJson: beanJson), options: _short);

  @override
  Future<void> deleteProfiles(List<int> ids) =>
      _niko.deleteProfiles(niko.ProfileIds(ids: ids.map(Int64.new)), options: _short);

  @override
  Future<String> exportConfig(int id) async =>
      (await _niko.exportConfig(niko.ProfileId(id: Int64(id)), options: _short)).config;

  @override
  Future<String> shareLink(int id) async =>
      (await _niko.shareProfile(niko.ProfileId(id: Int64(id)), options: _short)).link;

  @override
  Future<void> connect(int profileId, {ConnectMode? mode}) => _niko.connect(
        niko.ConnectRequest(
          profileId: Int64(profileId),
          mode: switch (mode) {
            null => null,
            ConnectMode.proxy => niko.ConnectRequest_Mode.PROXY,
            ConnectMode.vpn => niko.ConnectRequest_Mode.VPN,
          },
        ),
        options: _connect,
      );

  /// The settings by their fields' names (the JSON names, the app's), each field's value or its default.
  static Map<String, Object> _settings(niko.Settings settings) => {
        for (final field in settings.info_.fieldInfo.values) field.name: settings.getField(field.tagNumber) as Object,
      };

  @override
  Future<Map<String, Object>> settings() async => _settings(await _niko.getSettings(niko.Empty(), options: _short));

  @override
  Future<Map<String, Object>> updateSettings(Map<String, Object> values) async {
    final settings = niko.Settings();
    final fields = <String>[];
    for (final MapEntry(:key, :value) in values.entries) {
      final field = settings.info_.byName[key];
      if (field == null) throw ArgumentError.value(key, 'values', 'no such setting');
      settings.setField(field.tagNumber, value);
      fields.add(field.protoName);
    }
    return _settings(
      await _niko.updateSettings(niko.SettingsUpdate(settings: settings, fields: fields), options: _short),
    );
  }

  @override
  Future<void> moveProfiles(List<int> ids, {required int groupId, int before = 0}) => _niko.moveProfiles(
        niko.MoveRequest(ids: ids.map(Int64.new), groupId: Int64(groupId), before: Int64(before)),
        options: _short,
      );

  @override
  Future<List<int>> importLinks(String text, {int groupId = 0}) =>
      _importProfiles(niko.ImportInput(text: text), groupId);

  @override
  Future<List<int>> importFile(ImportFile file, {int groupId = 0}) =>
      _importProfiles(niko.ImportInput(file: file.bytes, fileName: file.name), groupId);

  Future<List<int>> _importProfiles(niko.ImportInput input, int groupId) async {
    final request = niko.ImportRequest(input: input, groupId: Int64(groupId));
    // the task's steps, then its result: the last, done
    niko.TaskProgress? result;
    await for (final progress in _niko.import(request, options: _long)) {
      if (progress.done) result = progress;
    }
    if (result == null) throw GrpcError.unknown('the import ended without its result');
    if (result.code != StatusCode.ok) throw GrpcError.custom(result.code, result.error);
    return List.unmodifiable(result.ids.map((id) => id.toInt()));
  }

  /// A task's result: the last of its steps, done.
  Future<TaskResult> _taskResult(Stream<niko.TaskProgress> steps) async {
    niko.TaskProgress? result;
    await for (final progress in steps) {
      if (progress.done) result = progress;
    }
    if (result == null) throw GrpcError.unknown('the task ended without its result');
    return TaskResult(
      code: result.code,
      error: result.error,
      line: result.line,
      groupId: result.groupId.toInt(),
      ids: List.unmodifiable(result.ids.map((id) => id.toInt())),
      nodeId: result.nodeId,
      pin: !result.hasPin()
          ? null
          : PinNeeded(host: result.pin.host, left: result.pin.left, wrong: result.pin.wrong),
    );
  }

  @override
  Future<TaskResult> importSubscription(String text) =>
      _taskResult(_niko.import(niko.ImportRequest(input: niko.ImportInput(text: text)), options: _tasks));

  @override
  Future<TaskResult> refreshSubscription(int groupId) =>
      _taskResult(_niko.refresh(niko.RefreshRequest(groupId: Int64(groupId)), options: _tasks));

  @override
  Future<List<NodeRow>> nodes() async {
    final list = await _niko.listNodes(niko.Empty(), options: _short);
    return List.unmodifiable(
      list.nodes.map(
        (n) => NodeRow(
          id: n.id,
          host: n.host,
          name: n.name,
          note: n.note,
          groupId: n.groupId.toInt(),
          profiles: n.profiles,
          dnsName: n.dnsName,
          subscription: n.subscription,
          updated: n.updated.toInt(),
          expires: n.expires.toInt(),
          nextUpdate: n.nextUpdate.toInt(),
          refused: n.refused,
          failed: n.failed,
          error: n.error,
          traffic: !n.hasTraffic()
              ? null
              : NodeTraffic(
                  used: n.traffic.used.toInt(),
                  limit: n.traffic.limit.toInt(),
                  since: n.traffic.since.toInt(),
                  reset: n.traffic.reset.toInt(),
                  exhausted: n.traffic.exhausted,
                  nearLimit: n.traffic.nearLimit,
                ),
          minVersion: n.minVersion,
          refusedVersion: n.refusedVersion,
          clockSkew: n.clockSkew.toInt(),
          updating: n.updating,
          unreadable: n.unreadable,
          admin: n.admin,
          provenOnly: n.provenOnly,
          lan: !n.hasLan()
              ? null
              : NodeLan(
                  offered: n.lan.offered,
                  show: n.lan.show,
                  listed: n.lan.listed,
                  ready: n.lan.ready,
                  relayMbps: n.lan.relayMbps,
                  restartNeeded: n.lan.restartNeeded,
                  devices: [for (final d in n.lan.devices) LanDevice(name: d.name, host: d.host, address: d.address)],
                ),
        ),
      ),
    );
  }

  @override
  Future<TaskResult> importNode(String text, {String pin = ''}) =>
      _taskResult(_niko.import(niko.ImportRequest(input: niko.ImportInput(text: text), pin: pin), options: _tasks));

  @override
  Future<TaskResult> refreshNode(String id) =>
      _taskResult(_niko.refresh(niko.RefreshRequest(nodeId: id), options: _tasks));

  @override
  Future<void> deleteNode(String id) => _niko.deleteNode(niko.NodeId(id: id), options: _short);

  @override
  Future<void> showOnNodeLan(String id, {required bool show}) =>
      _niko.showOnNodeLan(niko.NodeLanRequest(nodeId: id, show: show), options: _short);

  @override
  Future<HomeNetworks> homeNetworks() async {
    final got = await _niko.getHomeNetworks(niko.Empty(), options: _short);
    return HomeNetworks(
      trusted: [for (final n in got.networks) HomeNetwork(key: n.key, name: n.name)],
      interface: got.interface,
      router: got.router,
      key: got.key,
      active: got.active,
    );
  }

  @override
  Future<void> trustNetwork(HomeNetwork network) =>
      _niko.trustHomeNetwork(niko.HomeNetwork(key: network.key, name: network.name), options: _short);

  @override
  Future<void> forgetNetwork(String key) => _niko.forgetHomeNetwork(niko.HomeNetworkKey(key: key), options: _short);

  @override
  Future<NodeRulesInfo> nodeRules(String id) async {
    final r = await _niko.getNodeRules(niko.NodeId(id: id), options: _short);
    final lists = r.lists;
    return NodeRulesInfo(
      nodeId: r.nodeId,
      rules: List.unmodifiable(r.rules.map(_nodeRule)),
      lists: RuleListsInfo(
        version: lists.version.toInt(),
        issued: lists.issued.toInt(),
        source: lists.source,
        freshness: lists.freshness,
        expires: lists.expires.toInt(),
        reference: lists.reference,
        lastOk: lists.lastOk.toInt(),
        lastTry: lists.lastTry.toInt(),
        failures: lists.failures,
        checking: lists.checking,
        waiting: lists.waiting,
        alarms: List.unmodifiable(lists.alarms.map((a) => RuleListsAlarm(a.code, nodeId: a.nodeId))),
      ),
      news: !r.hasNews()
          ? null
          : NodeRulesNote(
              id: r.news.id.toInt(),
              rules: List.unmodifiable(r.news.rules.map(_nodeRule)),
              direct: r.news.direct,
            ),
      restartNeeded: r.restartNeeded,
    );
  }

  static NodeRuleRow _nodeRule(niko.NodeRule r) => NodeRuleRow(
        set: r.set,
        action: r.action,
        fallback: r.fallback,
        relayWay: r.relayWay,
        relayCountry: r.relayCountry,
        state: r.state,
        reason: r.reason,
        setKind: r.setKind,
        setCountry: r.setCountry,
        setNames: List.unmodifiable(r.setNames),
        own: !r.hasOwn()
            ? null
            : OwnSetSize(
                names: r.own.names.toInt(),
                subnets: r.own.subnets.toInt(),
                // unsigned on the wire: the largest number is all of the space
                ipv4: double.parse(r.own.ipv4.toStringUnsigned()) / 4294967296.0,
                ipv6: double.parse(r.own.ipv664.toStringUnsigned()) / 18446744073709551616.0,
              ),
      );

  @override
  Future<Map<String, Object?>> nodeAdmin(String id, String method, [Map<String, Object?> body = const {}]) async {
    // the daemon's own limit is 90 s; a little over it, so that its answer is the one heard
    final niko.NodeAdminReply reply;
    try {
      reply = await _niko.nodeAdminCall(
        niko.NodeAdminRequest(nodeId: id, method: method, body: body.isEmpty ? '' : jsonEncode(body)),
        options: CallOptions(timeout: const Duration(seconds: 100)),
      );
    } on GrpcError catch (e) {
      if (adminCallLost(method, e)) throw AdminError(message: e.message ?? '', lost: true);
      rethrow;
    }
    if (reply.lost || reply.code.isNotEmpty) {
      throw AdminError(code: reply.code, message: reply.message, lost: reply.lost);
    }
    final Object? answer = reply.body.isEmpty ? const <String, Object?>{} : jsonDecode(reply.body);
    if (answer is! Map<String, Object?>) throw const FormatException('the node\'s answer is no object');
    return answer;
  }

  @override
  Future<void> checkNodeRules() => _niko.checkNodeRules(niko.Empty(), options: _short);

  static RuleRow _rule(niko.Rule r) => RuleRow(
        id: r.id.toInt(),
        name: r.name,
        order: r.order.toInt(),
        enabled: r.enabled,
        domains: r.domains,
        ip: r.ip,
        port: r.port,
        sourcePort: r.sourcePort,
        network: r.network,
        source: r.source,
        protocol: r.protocol,
        outbound: r.outbound.toInt(),
        programs: List.unmodifiable(r.programs),
        dpiBypass: r.dpiBypass,
        config: r.config,
        packages: r.packages,
      );

  @override
  Future<List<RuleRow>> rules() async =>
      List.unmodifiable((await _niko.listRules(niko.Empty(), options: _short)).rules.map(_rule));

  @override
  Future<RuleRow> saveRule(RuleRow rule) async => _rule(
        await _niko.saveRule(
          niko.Rule(
            id: Int64(rule.id),
            name: rule.name,
            enabled: rule.enabled,
            domains: rule.domains,
            ip: rule.ip,
            port: rule.port,
            sourcePort: rule.sourcePort,
            network: rule.network,
            source: rule.source,
            protocol: rule.protocol,
            outbound: Int64(rule.outbound),
            programs: rule.programs,
            dpiBypass: rule.dpiBypass,
            config: rule.config,
          ),
          options: _short,
        ),
      );

  @override
  Future<void> deleteRules(List<int> ids) => _niko.deleteRules(niko.RuleIds(ids: ids.map(Int64.new)), options: _short);

  @override
  Future<void> moveRules(List<int> ids, {int before = 0}) =>
      _niko.moveRules(niko.MoveRulesRequest(ids: ids.map(Int64.new), before: Int64(before)), options: _short);

  @override
  Future<PresetApplied> applyRussiaPreset({required String blockedName, required String directName}) async {
    final result = await _niko.applyPreset(
      niko.PresetRequest(preset: niko.PresetRequest_Preset.RUSSIA, blockedName: blockedName, directName: directName),
      options: _short,
    );
    return PresetApplied(rules: List.unmodifiable(result.rules.map(_rule)), ruleSets: List.unmodifiable(result.ruleSets));
  }

  @override
  Future<RuleSetStatus> ruleSets() async {
    final list = await _niko.listRuleSets(niko.Empty(), options: _short);
    return RuleSetStatus(
      updateHours: list.updateHours,
      ruleSets: List.unmodifiable(
        list.ruleSets.map(
          (r) => RuleSetRow(
            item: r.item,
            url: r.url,
            fetchable: r.fetchable,
            enabled: r.enabled,
            downloaded: r.downloaded,
            size: r.size.toInt(),
            updated: r.updated.toInt(),
            kinds: r.kinds,
            error: r.error,
            updating: r.updating,
            pending: r.pending,
            waiting: r.waiting,
          ),
        ),
      ),
    );
  }

  @override
  Future<TaskResult> updateRuleSets({List<String> items = const [], bool force = false}) =>
      _taskResult(_niko.updateRuleSets(niko.RuleSetRequest(items: items, force: force), options: _ruleSetTasks));

  static niko.UpdateRequest _update(UpdateKind kind, String installed, [String version = '']) => niko.UpdateRequest(
        kind: switch (kind) {
          UpdateKind.setup => niko.UpdateRequest_Kind.WINDOWS_SETUP,
          UpdateKind.portable => niko.UpdateRequest_Kind.WINDOWS_PORTABLE,
          UpdateKind.deb => niko.UpdateRequest_Kind.DEB,
        },
        installed: installed,
        version: version,
      );

  @override
  Future<UpdateFound?> checkUpdate(UpdateKind kind, String installed, {bool throughCore = false}) async {
    final reply = await _niko.checkUpdate(_update(kind, installed)..throughCore = throughCore, options: _long);
    return reply.version.isEmpty
        ? null
        : UpdateFound(version: reply.version, file: reply.file, size: reply.size.toInt());
  }

  @override
  Stream<UpdatePart> fetchUpdate(UpdateKind kind, String installed, String version) => _niko
      .fetchUpdate(_update(kind, installed, version))
      .map((chunk) => UpdatePart(chunk.done.toInt(), chunk.data));

  @override
  Future<InstallOutcome> installUpdate(String path) async {
    final reply = await _desktop.installUpdate(InstallUpdateRequest(installerPath: path), options: _long);
    return switch (reply.result) {
      InstallUpdateResult.INSTALL_UPDATE_RESULT_STARTED => InstallOutcome.started,
      InstallUpdateResult.INSTALL_UPDATE_RESULT_SIGNER_MISMATCH => InstallOutcome.anotherSigner,
      InstallUpdateResult.INSTALL_UPDATE_RESULT_NOT_NEWER => InstallOutcome.notNewer,
      final other => throw GrpcError.unknown('the service answered $other'),
    };
  }

  @override
  Future<void> setLocale(String locale) async {
    await _desktop.setLocale(SetLocaleRequest(locale: locale), options: _short);
  }

  @override
  Future<void> close() => _channel.shutdown();
}

final _terminalColours = RegExp('\x1b\\[[0-9;]*m');

/// A log line without the colour codes the core writes for a terminal.
String plainLogText(String line) => line.replaceAll(_terminalColours, '');
