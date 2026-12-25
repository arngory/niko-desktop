// This is a generated file - do not edit.
//
// Generated from niko/v1/niko_service.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:grpc/service_api.dart' as $grpc;
import 'package:protobuf/protobuf.dart' as $pb;

import 'niko_service.pb.dart' as $0;

export 'niko_service.pb.dart';

@$pb.GrpcServiceName('niko.v1.NikoService')
class NikoServiceClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  NikoServiceClient(super.channel, {super.options, super.interceptors});

  /// What this daemon is. Any caller the daemon verified.
  $grpc.ResponseFuture<$0.Info> getInfo(
    $0.GetInfoRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getInfo, request, options: options);
  }

  /// Which rule of the running core a connection would match and where it would go; no connection is made. The
  /// daemon's owner only: it reads the owner's core; it runs outside the daemon's lifecycle lock, so a stop does not
  /// wait for its lookups. FAILED_PRECONDITION when no core runs; ABORTED when the core stopped during the test (its
  /// answer would be a closing core's, not the running one's).
  $grpc.ResponseFuture<$0.RouteTestResult> routeTest(
    $0.RouteTestRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$routeTest, request, options: options);
  }

  /// What changes in the store, and the results of its tasks: first a reset with the revision now, then each change;
  /// a reset again where some were lost. A change says what changed: the window reads it again.
  $grpc.ResponseStream<$0.Change> watch(
    $0.WatchRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$watch, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// The groups, in their order.
  $grpc.ResponseFuture<$0.GroupList> listGroups(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listGroups, request, options: options);
  }

  /// The profiles of a group, or of all, in the list's order: rows, without their beans. NOT_FOUND for no such group.
  $grpc.ResponseFuture<$0.ProfileList> listProfiles(
    $0.ListProfilesRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listProfiles, request, options: options);
  }

  /// A profile with its bean. NOT_FOUND; FAILED_PRECONDITION where its secrets cannot be opened on this machine.
  $grpc.ResponseFuture<$0.Profile> getProfile(
    $0.ProfileId request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getProfile, request, options: options);
  }

  /// A profile from its type and bean: a new one (id 0) at the end of its group, or the one of its id with a new bean of
  /// the same type, where it is. INVALID_ARGUMENT for a bean that is not one of its type.
  $grpc.ResponseFuture<$0.Profile> saveProfile(
    $0.Profile request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$saveProfile, request, options: options);
  }

  /// Deletes the profiles of those ids that are there.
  $grpc.ResponseFuture<$0.Empty> deleteProfiles(
    $0.ProfileIds request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteProfiles, request, options: options);
  }

  /// Puts profiles, in their order, into a group before one of its profiles or at its end.
  /// FAILED_PRECONDITION for a raycontrol node's: its rules and credentials go with the node's group.
  $grpc.ResponseFuture<$0.Empty> moveProfiles(
    $0.MoveRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$moveProfiles, request, options: options);
  }

  /// A group: of the user's own (BASIC), a new one (id 0) or a new name; of a subscription (SUBSCRIPTION, D-SUB-01,
  /// -02, -08), a new one with its subscription's address and settings (its name the app's default, "Subscription
  /// #…", where none is given, which its first update replaces by the provider's), or the name and settings of one;
  /// what its updates set is kept. Saving makes no update: Refresh does. INVALID_ARGUMENT for an address that is no
  /// http(s) URL, an interval under 15 minutes; FAILED_PRECONDITION for a group of the other type.
  $grpc.ResponseFuture<$0.Group> saveGroup(
    $0.Group request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$saveGroup, request, options: options);
  }

  /// Deletes a group and its profiles; the ungrouped group stays (FAILED_PRECONDITION).
  $grpc.ResponseFuture<$0.Empty> deleteGroup(
    $0.GroupId request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteGroup, request, options: options);
  }

  /// The profile the window connects with (D-MAIN-07): kept in state.json, none (0) once deleted. Watch says SELECTED
  /// with its id, or no id for none. Id 0 selects none; NOT_FOUND for no such profile; FAILED_PRECONDITION for one whose
  /// secrets cannot be opened on this machine.
  $grpc.ResponseFuture<$0.Empty> select(
    $0.ProfileId request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$select, request, options: options);
  }

  /// The selected profile; id 0: none.
  $grpc.ResponseFuture<$0.ProfileId> getSelected(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getSelected, request, options: options);
  }

  /// The link to share a profile by (D-PROFILE-07), as the app writes it: a link of its type's own, else sn://.
  /// NOT_FOUND; FAILED_PRECONDITION where its secrets cannot be opened on this machine, and for a raycontrol node's
  /// profile (its rows are this device's: another device registers with an invite of its own); UNIMPLEMENTED for a kind
  /// with no link (a plugin's profile).
  $grpc.ResponseFuture<$0.ShareLink> shareProfile(
    $0.ProfileId request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$shareProfile, request, options: options);
  }

  /// The core's config of a profile, for another sing-box or a look at it, as the app exports one: built with the
  /// computer's settings and rules, the rule-sets by their addresses, the app's own secrets replaced by a word that says
  /// so, the profile's credentials in it. It starts nothing. NOT_FOUND; FAILED_PRECONDITION as ShareProfile's, and
  /// where an enabled rule sends traffic to a raycontrol node's profile; INVALID_ARGUMENT for a profile no config can be
  /// built of; UNIMPLEMENTED for a plugin's (23).
  $grpc.ResponseFuture<$0.ExportedConfig> exportConfig(
    $0.ProfileId request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$exportConfig, request, options: options);
  }

  /// Builds the config of a profile in the daemon, as the app builds it, for this computer (Windows or Linux) with the
  /// computer's settings (GetSettings) in the mode asked, else theirs, and starts the core with it (reloads the one
  /// running), as DesktopService.StartService starts a config with no options: the caller becomes the daemon's owner.
  /// By default proxy mode: the local proxy on 127.0.0.1:2080 with no login, on Windows the caller's system proxy too
  /// (system_proxy), set by the daemon for the caller; VPN mode is the TUN, which the core opens only with the daemon's
  /// privileges. FAILED_PRECONDITION for no profile selected, one
  /// whose secrets cannot be opened on this machine, or settings whose secrets cannot; NOT_FOUND; INVALID_ARGUMENT for
  /// a profile the build refuses, or no such mode; UNIMPLEMENTED for a plugin's profile; PERMISSION_DENIED where another
  /// user owns the daemon; the core's own error for a config it refuses or cannot start.
  /// A Connect that fails says in its error what runs now. Refused before the core is touched (all but the core's
  /// own error), it leaves the core as it was: "…; still connected through NAME (id N)". The core stops what it runs
  /// before it takes a new config, so where the core refuses the config or cannot start it, the profile that ran is
  /// connected again as it was ("…; connected again through NAME (id N)") or, where that fails too or nothing of the
  /// caller's ran, the error ends "…; not connected". Info.connection says the same at any time.
  $grpc.ResponseFuture<$0.Empty> connect(
    $0.ConnectRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$connect, request, options: options);
  }

  /// The computer's settings (D-SET-05, -16, -18): what Connect builds the config with. FAILED_PRECONDITION where
  /// their secrets were sealed by another machine or account: they are to be set again.
  $grpc.ResponseFuture<$0.Settings> getSettings(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getSettings, request, options: options);
  }

  /// Sets the settings named to their values in the request, the others as they were, in one write: the settings
  /// then. Watch says SETTINGS. INVALID_ARGUMENT for a name that is no field of Settings, or a value it may not have,
  /// and nothing is changed; FAILED_PRECONDITION where the secrets cannot be opened on this machine and the change
  /// does not set them again.
  $grpc.ResponseFuture<$0.Settings> updateSettings(
    $0.SettingsUpdate request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$updateSettings, request, options: options);
  }

  /// What an input is and what its import would add; nothing is written, and no store is needed.
  $grpc.ResponseFuture<$0.ImportPreview> recognize(
    $0.ImportInput request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$recognize, request, options: options);
  }

  /// Imports an input: the task's progress, then its result, the last message (done). Share links and sn://; a
  /// subscription's link (http(s), clash://install-config, another client's "add subscription" link) makes a group of
  /// that subscription and updates it, as the app's import does: the result names the group (group_id). A raycontrol
  /// node's invite (rcinv1, RCINV2, RCINV3) registers this computer with the node (D-ADD-06), a device package
  /// (rcdev1) is kept as it is; either way the node is kept with its device key sealed, and its subscription fetched
  /// into a group of its own (the result names the node, node_id, and its group). An invite that needs a PIN and has
  /// none, or a wrong one, ends with pin (FAILED_PRECONDITION): the window asks for it and imports again with it; the
  /// client key the first try made is sent again, so a retry after an answer that was lost gets the same device. A
  /// whole group shared as sn://subscription is recognized, its import UNIMPLEMENTED.
  $grpc.ResponseStream<$0.TaskProgress> import(
    $0.ImportRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$import, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// Updates a subscription's group (D-SUB-03), or every one (group_id 0), as the app's update does: the answer
  /// fetched, its profiles merged into the group's, its traffic and expiry kept (Subscription). A task, as Import is:
  /// its progress, then its result; the result in Watch too, and the group's change. The daemon updates the groups
  /// that say so on their own, by their interval. NOT_FOUND; FAILED_PRECONDITION for a group of no subscription or
  /// one whose address cannot be opened on this machine (to be given again); ABORTED where an update of the group runs
  /// already; UNAVAILABLE where the provider did not answer, INVALID_ARGUMENT where its answer has no profiles,
  /// PERMISSION_DENIED where its panel refused this device: as the result's code.
  $grpc.ResponseStream<$0.TaskProgress> refresh(
    $0.RefreshRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$refresh, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// The raycontrol nodes (D-NODE-01…07, D-MAIN-13), in the order imported: what their packages and last
  /// subscriptions say, never their keys. Watch says NODES. A node's subscription is fetched by Refresh (node_id, or
  /// its group's id), and by the daemon on its own when its next update is due.
  $grpc.ResponseFuture<$0.NodeList> listNodes(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listNodes, request, options: options);
  }

  /// Removes a node with its device key, its group and its profiles (D-NODE-07): it comes back only with a new
  /// invite. NOT_FOUND.
  $grpc.ResponseFuture<$0.Empty> deleteNode(
    $0.NodeId request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteNode, request, options: options);
  }

  /// This computer is shown to the user's other devices on the node (raycontrol lan-v1), or hidden: the choice goes to the
  /// node with an update that starts at once, whose end is told as Refresh's (Change NODES, Node.lan). Hidden, a running
  /// core drops the network without waiting for the node. FAILED_PRECONDITION where the node gives no subscription.
  $grpc.ResponseFuture<$0.Empty> showOnNodeLan(
    $0.NodeLanRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$showOnNodeLan, request, options: options);
  }

  /// The networks the user trusts, where their devices on a node's LAN link to each other directly (28), and the network
  /// this computer is in now. The link itself is the setting lan_direct; Watch says SETTINGS for a change of these, of the
  /// network and of the link.
  $grpc.ResponseFuture<$0.HomeNetworks> getHomeNetworks(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getHomeNetworks, request, options: options);
  }

  /// Trusts the network this computer is in, or gives a trusted one another name. FAILED_PRECONDITION where key is neither:
  /// the computer has left it since. INVALID_ARGUMENT for a name of nothing or of more than 64 characters.
  $grpc.ResponseFuture<$0.HomeNetworks> trustHomeNetwork(
    $0.HomeNetwork request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$trustHomeNetwork, request, options: options);
  }

  /// NOT_FOUND.
  $grpc.ResponseFuture<$0.HomeNetworks> forgetHomeNetwork(
    $0.HomeNetworkKey request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$forgetHomeNetwork, request, options: options);
  }

  /// The rules a node's subscription enforces (raycontrol's rules-v1, 17): what its administrator set above the user's
  /// own rules, each with what it does on this computer now, and the lists they stand on (RuleLists, one state for all
  /// of the caller's nodes). On a computer a rule matches by its set's names and subnets, never by a program
  /// (rules-v1 §7.4). Watch says NODE_RULES. A node without rules answers with none. NOT_FOUND.
  $grpc.ResponseFuture<$0.NodeRules> getNodeRules(
    $0.NodeId request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getNodeRules, request, options: options);
  }

  /// Checks the lists against GitHub now, as the daemon does on its own once a week: through the caller's own running
  /// core alone, never around it. It returns once the check has begun (RuleLists.checking); Watch says NODE_RULES when
  /// it ended. FAILED_PRECONDITION where no core runs or the running one is another user's, ABORTED where a check runs.
  $grpc.ResponseFuture<$0.Empty> checkNodeRules(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$checkNodeRules, request, options: options);
  }

  /// One call to the remote API of a node this computer is an admin device of (Node.admin; raycontrol's api-v1, 17): its
  /// users, services, devices, DNS, access, updates and attest settings. The device's key and client certificate stay in
  /// the daemon, which knocks and asks. The method is a name of the daemon's own list (libcore/nikoservice,
  /// nodeadmin.go), the body and the answer are its messages in the protobuf JSON mapping. A call is sent once: where its
  /// answer was lost it may have taken effect (NodeAdminReply.lost), and only the user repeats it. What the node itself
  /// refused is in the reply, not the call's status. NOT_FOUND; PERMISSION_DENIED for a method not on the list;
  /// INVALID_ARGUMENT for a body that is no JSON object; FAILED_PRECONDITION where this computer is no admin of the node
  /// or its keys cannot be opened here; UNAVAILABLE where the node did not answer.
  $grpc.ResponseFuture<$0.NodeAdminReply> nodeAdminCall(
    $0.NodeAdminRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$nodeAdminCall, request, options: options);
  }

  /// The window's own newer release (arngory/niko-desktop, vX.Y.Z), its list of files checked against the keys the daemon
  /// has (nikoupdater); empty for none. Asked of GitHub through the caller's running core, with none running from this
  /// computer's own address. INVALID_ARGUMENT for a version that is no release's; FAILED_PRECONDITION while another
  /// user's core runs; DATA_LOSS for a release that is not signed as it must be; UNAVAILABLE where GitHub did not answer,
  /// RESOURCE_EXHAUSTED where it takes no more questions from the address for now; PERMISSION_DENIED where its name leads
  /// another user than the daemon's owner to an address in this network.
  $grpc.ResponseFuture<$0.Update> checkUpdate(
    $0.UpdateRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$checkUpdate, request, options: options);
  }

  /// Its file for this copy of the window: how much has come, then, once it is whole and the one of the signed list, its
  /// bytes in order. Nothing is installed. One at a time for each user (ABORTED); ABORTED too where the newest release is
  /// not the version asked for any more; INTERNAL where the file could not be written; else as CheckUpdate.
  $grpc.ResponseStream<$0.UpdateChunk> fetchUpdate(
    $0.UpdateRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$fetchUpdate, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// The route rules (D-RULES-01), in the order the build takes them: what Connect builds the config with, the
  /// enabled ones. Watch says RULES.
  $grpc.ResponseFuture<$0.RuleList> listRules(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listRules, request, options: options);
  }

  /// Saves a rule: a new one (id 0) at the end, or the one of that id with these fields where it is (its order and
  /// its apps stay). The rule as saved. INVALID_ARGUMENT for what a rule may not be (an outbound that is no profile, a
  /// network other than tcp or udp, its own JSON not an object, a list over 1 MiB); NOT_FOUND.
  $grpc.ResponseFuture<$0.Rule> saveRule(
    $0.Rule request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$saveRule, request, options: options);
  }

  $grpc.ResponseFuture<$0.Empty> deleteRules(
    $0.RuleIds request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$deleteRules, request, options: options);
  }

  /// Puts rules, in the order given, before another one (0: at the end); the rules are numbered again from 1.
  /// NOT_FOUND; INVALID_ARGUMENT for no rule, or one to put them before that is not there or among them.
  $grpc.ResponseFuture<$0.Empty> moveRules(
    $0.MoveRulesRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$moveRules, request, options: options);
  }

  /// A ready-made set of rules (D-RULES-05): Russia's two replace its rules there are, at the end. The rules added;
  /// their rule-sets are downloaded by UpdateRuleSets (rule_sets).
  $grpc.ResponseFuture<$0.PresetResult> applyPreset(
    $0.PresetRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$applyPreset, request, options: options);
  }

  /// The rule-sets the rules name that the daemon downloads (BG-09, D-RULES-03): each with its file, when it was
  /// fetched, what it holds, its last download's error, and whether it waits for a connection. Watch says RULE_SETS.
  $grpc.ResponseFuture<$0.RuleSetList> listRuleSets(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listRuleSets, request, options: options);
  }

  /// Downloads rule-sets (D-RULES-03): those asked, or those of the enabled rules, each missing or older than the
  /// update interval (rule_set_update_hours), or each with force. Through the caller's own running core alone, as an
  /// app's connection goes: the route rules decide a list's host (a direct rule's directly, a rejected one refused, any
  /// other through the proxy), in proxy mode and in VPN mode alike, never from the computer's own address around the
  /// core. FAILED_PRECONDITION, before anything is asked, where no core runs (the lists wait for the caller's
  /// connection: RuleSet.waiting) or where the running one is another user's. The limits are the app's (https alone,
  /// 32 MiB, 120 s in all, 30 s without a byte); a list replaces its file only once the core's reader takes it
  /// (libcore's CheckRuleSet), and a list a DNS rule can not take replaces one it can only at the next Connect
  /// (RuleSet.pending). A task, as Refresh is; the result's code the first failure's (UNAVAILABLE where a server did
  /// not answer, INVALID_ARGUMENT for what is not a rule-set or not https, ABORTED where an update runs already,
  /// FAILED_PRECONDITION where the core stopped during it: the lists not fetched wait). The core takes a list it
  /// started without when it starts again. While the core runs, the daemon updates its owner's enabled rules' lists
  /// on its own, by the interval, and those missing after each Connect.
  $grpc.ResponseStream<$0.TaskProgress> updateRuleSets(
    $0.RuleSetRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$updateRuleSets, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// Tests profiles without a connection (D-MAIN-08, -12, D-PROFILE-06), as the app's group test does: a TCP ping
  /// (TCP_PING: the time to connect to the profile's server from this computer, around the TUN while the core runs,
  /// with no core; the profiles of no TCP server, Hysteria, TUIC, WireGuard and a custom config, are left out) or a
  /// URL test (URL_TEST: a core of the profile's own test config, its request to the connection test's address timed
  /// as the app times it). 5 profiles at a time, 3 s a ping and 5 s a URL test, 10 minutes in all. Each profile's
  /// result as the task's progress (test), then the task's result: the profiles tested (ids), DEADLINE_EXCEEDED where
  /// the time ran out. The results are kept with the profiles (Profile.test), and Watch says TESTS with their ids.
  /// Unlike Import, the test ends with its stream, as the app's stops with its sheet: what was tested by then is
  /// kept. Any caller the daemon verified pings; another user than the core's owner not while the core runs
  /// (FAILED_PRECONDITION: the socket would go into the owner's TUN; a core started during a ping leaves it UNTESTED),
  /// to global unicast addresses alone (none private, CGNAT, link-local, reserved or of a TUN's FakeIP; an IPv4 one
  /// in the well-known NAT64 prefix or 6to4 as that one, none of a local-use NAT64 prefix; else UNTESTED, said and
  /// not kept), 120 profiles a minute. The URL test is the daemon's owner's alone (PERMISSION_DENIED): its core runs
  /// with the daemon's rights, and a profile's own config (a custom config, its custom JSON) names files and ports the
  /// core would open as the daemon. ABORTED where a test of the user's runs already; NOT_FOUND for no such group;
  /// INVALID_ARGUMENT for no such mode.
  $grpc.ResponseStream<$0.TaskProgress> testProfiles(
    $0.TestRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$testProfiles, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// ICMP echo through the connected profile, with no TUN and no ping of the system's, so with no privileges in proxy
  /// mode too: the daemon builds the echo requests itself and hands them to the ICMP port of the running core's
  /// outbound, as the TUN hands it an app's, with a return path of its own beside the TUN's. The outbound is the
  /// profile's ("proxy"; where the config names none so, its final one), of a selector or an automatic choice the
  /// member chosen now: of a chain its exit hop, whose server sends the echo. It carries ICMP where the core gives it
  /// such a port: a naive profile of a raycontrol node with ICMP on (icmp=1 in its link, raycontrol icmp-v1), in proxy
  /// mode always, in VPN mode with the setting icmp_through_node, as the TUN's own pings then go; a WireGuard profile.
  /// A name is resolved by the core's DNS, through its rules, never the system's. The messages: start, then each
  /// probe's outcome as it is known (a reply, an error of a router's or the node's, or its timeout), then the summary.
  /// The daemon's owner only, outside the daemon's lifecycle lock, as RouteTest. FAILED_PRECONDITION when no core runs,
  /// for a profile whose outbound carries no ICMP (said with the outbound's tag and type, at once, no probe sent), or
  /// none of the address's family, and where the node refused the ICMP stream (ICMP off there); INVALID_ARGUMENT for
  /// what a request may not ask, and through a naive node for an address that the node does not ping (not a public
  /// one: icmp-v1 §3, raycontrol's naive.Public), at once, no probe sent: Niko's refusal, not the node's answer (a
  /// WireGuard profile's far end may route to a private network, and takes it); NOT_FOUND for a name the core's DNS
  /// has no address for; ABORTED when the core stopped during the run. The run ends with its stream.
  $grpc.ResponseStream<$0.PingReply> ping(
    $0.PingRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$ping, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// The way beyond the node, hop by hop, as mtr's report: Ping's echo requests with a hop limit that grows from 1,
  /// each router on the way answering "time exceeded" for the one that ended at it, until the destination answers
  /// (or a router says unreachable or too big, or max_hops). The way from this computer to the node is the tunnel
  /// and has no router in it: hop 0 is the node, timed through the tunnel, hop 1 the first router after it (TraceStart
  /// says how the profile shows its node). The probes of a round go one after another at the request's rate, a round
  /// after a round, and never more than 48 wait for an answer: a raycontrol node takes 30 echoes a second of a user
  /// and keeps 64 waiting, each for 5 s, and drops silently what is over, which reads as loss. Once the hop that ends
  /// the way is known the rounds stop at it; behind 5 hops in a row that never answered nothing is probed (a
  /// destination that keeps silent). The messages: start, then each probe's outcome as it is known, then the summary
  /// with the hops' table. The profiles, the DNS, the policy and the errors are Ping's; one trace runs at a time
  /// (ABORTED for a second one).
  $grpc.ResponseStream<$0.TraceReply> trace(
    $0.TraceRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$trace, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// The running core's connection test, as the app's: the settings' connection-test URL fetched through the core's
  /// final outbound (the profile's exit, whatever the rules say of the URL's host), timed as the profiles' URL test
  /// (two requests on one connection, the second's time). FAILED_PRECONDITION where no core runs, ABORTED where it
  /// stops meanwhile, UNAVAILABLE with why where the request fails. The daemon's owner's, as Ping (16).
  $grpc.ResponseFuture<$0.ConnectionTest> testConnection(
    $0.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$testConnection, request, options: options);
  }

  /// Which address, and where, a lookup service sees the running core's final outbound come from: the profile's exit
  /// address. The service learns the node's address and when it was asked, so the window asks only on the user's
  /// request, after saying so. INVALID_ARGUMENT for a service not known; the rest as TestConnection's (16).
  $grpc.ResponseFuture<$0.ExitAddressReply> exitAddress(
    $0.ExitAddressRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$exitAddress, request, options: options);
  }

  /// The channel to a raycontrol node from this network, as the app's check of the channel: first the way to the node
  /// itself, around the TUN (which SPA carrier opened its port, the largest UDP datagram that came back), then each of
  /// its profiles in turn, through a core of its own as the URL test's: a download of up to 8 MiB and UDP round trips.
  /// They are measured at the node where it answers probes for that service (probe-v1), else by a download from
  /// speed.cloudflare.com and DNS queries to 1.1.1.1 through the profile, which learn the node's address: the window
  /// says so before it asks. A message for each step as it ends; nothing is kept. The daemon's owner's alone, as the URL
  /// test (PERMISSION_DENIED); ABORTED where a test of the user's runs already; NOT_FOUND for no such node;
  /// DEADLINE_EXCEEDED past 15 minutes. The check ends with its stream (21).
  $grpc.ResponseStream<$0.NodeCheck> checkNode(
    $0.NodeId request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(
        _$checkNode, $async.Stream.fromIterable([request]),
        options: options);
  }

  /// Forgets the traffic of a group's profiles (Profile.up and down); Watch says TRAFFIC. NOT_FOUND (22).
  $grpc.ResponseFuture<$0.Empty> clearTraffic(
    $0.GroupId request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$clearTraffic, request, options: options);
  }

  // method descriptors

  static final _$getInfo = $grpc.ClientMethod<$0.GetInfoRequest, $0.Info>(
      '/niko.v1.NikoService/GetInfo',
      ($0.GetInfoRequest value) => value.writeToBuffer(),
      $0.Info.fromBuffer);
  static final _$routeTest =
      $grpc.ClientMethod<$0.RouteTestRequest, $0.RouteTestResult>(
          '/niko.v1.NikoService/RouteTest',
          ($0.RouteTestRequest value) => value.writeToBuffer(),
          $0.RouteTestResult.fromBuffer);
  static final _$watch = $grpc.ClientMethod<$0.WatchRequest, $0.Change>(
      '/niko.v1.NikoService/Watch',
      ($0.WatchRequest value) => value.writeToBuffer(),
      $0.Change.fromBuffer);
  static final _$listGroups = $grpc.ClientMethod<$0.Empty, $0.GroupList>(
      '/niko.v1.NikoService/ListGroups',
      ($0.Empty value) => value.writeToBuffer(),
      $0.GroupList.fromBuffer);
  static final _$listProfiles =
      $grpc.ClientMethod<$0.ListProfilesRequest, $0.ProfileList>(
          '/niko.v1.NikoService/ListProfiles',
          ($0.ListProfilesRequest value) => value.writeToBuffer(),
          $0.ProfileList.fromBuffer);
  static final _$getProfile = $grpc.ClientMethod<$0.ProfileId, $0.Profile>(
      '/niko.v1.NikoService/GetProfile',
      ($0.ProfileId value) => value.writeToBuffer(),
      $0.Profile.fromBuffer);
  static final _$saveProfile = $grpc.ClientMethod<$0.Profile, $0.Profile>(
      '/niko.v1.NikoService/SaveProfile',
      ($0.Profile value) => value.writeToBuffer(),
      $0.Profile.fromBuffer);
  static final _$deleteProfiles = $grpc.ClientMethod<$0.ProfileIds, $0.Empty>(
      '/niko.v1.NikoService/DeleteProfiles',
      ($0.ProfileIds value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$moveProfiles = $grpc.ClientMethod<$0.MoveRequest, $0.Empty>(
      '/niko.v1.NikoService/MoveProfiles',
      ($0.MoveRequest value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$saveGroup = $grpc.ClientMethod<$0.Group, $0.Group>(
      '/niko.v1.NikoService/SaveGroup',
      ($0.Group value) => value.writeToBuffer(),
      $0.Group.fromBuffer);
  static final _$deleteGroup = $grpc.ClientMethod<$0.GroupId, $0.Empty>(
      '/niko.v1.NikoService/DeleteGroup',
      ($0.GroupId value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$select = $grpc.ClientMethod<$0.ProfileId, $0.Empty>(
      '/niko.v1.NikoService/Select',
      ($0.ProfileId value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$getSelected = $grpc.ClientMethod<$0.Empty, $0.ProfileId>(
      '/niko.v1.NikoService/GetSelected',
      ($0.Empty value) => value.writeToBuffer(),
      $0.ProfileId.fromBuffer);
  static final _$shareProfile = $grpc.ClientMethod<$0.ProfileId, $0.ShareLink>(
      '/niko.v1.NikoService/ShareProfile',
      ($0.ProfileId value) => value.writeToBuffer(),
      $0.ShareLink.fromBuffer);
  static final _$exportConfig =
      $grpc.ClientMethod<$0.ProfileId, $0.ExportedConfig>(
          '/niko.v1.NikoService/ExportConfig',
          ($0.ProfileId value) => value.writeToBuffer(),
          $0.ExportedConfig.fromBuffer);
  static final _$connect = $grpc.ClientMethod<$0.ConnectRequest, $0.Empty>(
      '/niko.v1.NikoService/Connect',
      ($0.ConnectRequest value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$getSettings = $grpc.ClientMethod<$0.Empty, $0.Settings>(
      '/niko.v1.NikoService/GetSettings',
      ($0.Empty value) => value.writeToBuffer(),
      $0.Settings.fromBuffer);
  static final _$updateSettings =
      $grpc.ClientMethod<$0.SettingsUpdate, $0.Settings>(
          '/niko.v1.NikoService/UpdateSettings',
          ($0.SettingsUpdate value) => value.writeToBuffer(),
          $0.Settings.fromBuffer);
  static final _$recognize =
      $grpc.ClientMethod<$0.ImportInput, $0.ImportPreview>(
          '/niko.v1.NikoService/Recognize',
          ($0.ImportInput value) => value.writeToBuffer(),
          $0.ImportPreview.fromBuffer);
  static final _$import = $grpc.ClientMethod<$0.ImportRequest, $0.TaskProgress>(
      '/niko.v1.NikoService/Import',
      ($0.ImportRequest value) => value.writeToBuffer(),
      $0.TaskProgress.fromBuffer);
  static final _$refresh =
      $grpc.ClientMethod<$0.RefreshRequest, $0.TaskProgress>(
          '/niko.v1.NikoService/Refresh',
          ($0.RefreshRequest value) => value.writeToBuffer(),
          $0.TaskProgress.fromBuffer);
  static final _$listNodes = $grpc.ClientMethod<$0.Empty, $0.NodeList>(
      '/niko.v1.NikoService/ListNodes',
      ($0.Empty value) => value.writeToBuffer(),
      $0.NodeList.fromBuffer);
  static final _$deleteNode = $grpc.ClientMethod<$0.NodeId, $0.Empty>(
      '/niko.v1.NikoService/DeleteNode',
      ($0.NodeId value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$showOnNodeLan =
      $grpc.ClientMethod<$0.NodeLanRequest, $0.Empty>(
          '/niko.v1.NikoService/ShowOnNodeLan',
          ($0.NodeLanRequest value) => value.writeToBuffer(),
          $0.Empty.fromBuffer);
  static final _$getHomeNetworks =
      $grpc.ClientMethod<$0.Empty, $0.HomeNetworks>(
          '/niko.v1.NikoService/GetHomeNetworks',
          ($0.Empty value) => value.writeToBuffer(),
          $0.HomeNetworks.fromBuffer);
  static final _$trustHomeNetwork =
      $grpc.ClientMethod<$0.HomeNetwork, $0.HomeNetworks>(
          '/niko.v1.NikoService/TrustHomeNetwork',
          ($0.HomeNetwork value) => value.writeToBuffer(),
          $0.HomeNetworks.fromBuffer);
  static final _$forgetHomeNetwork =
      $grpc.ClientMethod<$0.HomeNetworkKey, $0.HomeNetworks>(
          '/niko.v1.NikoService/ForgetHomeNetwork',
          ($0.HomeNetworkKey value) => value.writeToBuffer(),
          $0.HomeNetworks.fromBuffer);
  static final _$getNodeRules = $grpc.ClientMethod<$0.NodeId, $0.NodeRules>(
      '/niko.v1.NikoService/GetNodeRules',
      ($0.NodeId value) => value.writeToBuffer(),
      $0.NodeRules.fromBuffer);
  static final _$checkNodeRules = $grpc.ClientMethod<$0.Empty, $0.Empty>(
      '/niko.v1.NikoService/CheckNodeRules',
      ($0.Empty value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$nodeAdminCall =
      $grpc.ClientMethod<$0.NodeAdminRequest, $0.NodeAdminReply>(
          '/niko.v1.NikoService/NodeAdminCall',
          ($0.NodeAdminRequest value) => value.writeToBuffer(),
          $0.NodeAdminReply.fromBuffer);
  static final _$checkUpdate = $grpc.ClientMethod<$0.UpdateRequest, $0.Update>(
      '/niko.v1.NikoService/CheckUpdate',
      ($0.UpdateRequest value) => value.writeToBuffer(),
      $0.Update.fromBuffer);
  static final _$fetchUpdate =
      $grpc.ClientMethod<$0.UpdateRequest, $0.UpdateChunk>(
          '/niko.v1.NikoService/FetchUpdate',
          ($0.UpdateRequest value) => value.writeToBuffer(),
          $0.UpdateChunk.fromBuffer);
  static final _$listRules = $grpc.ClientMethod<$0.Empty, $0.RuleList>(
      '/niko.v1.NikoService/ListRules',
      ($0.Empty value) => value.writeToBuffer(),
      $0.RuleList.fromBuffer);
  static final _$saveRule = $grpc.ClientMethod<$0.Rule, $0.Rule>(
      '/niko.v1.NikoService/SaveRule',
      ($0.Rule value) => value.writeToBuffer(),
      $0.Rule.fromBuffer);
  static final _$deleteRules = $grpc.ClientMethod<$0.RuleIds, $0.Empty>(
      '/niko.v1.NikoService/DeleteRules',
      ($0.RuleIds value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$moveRules = $grpc.ClientMethod<$0.MoveRulesRequest, $0.Empty>(
      '/niko.v1.NikoService/MoveRules',
      ($0.MoveRulesRequest value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
  static final _$applyPreset =
      $grpc.ClientMethod<$0.PresetRequest, $0.PresetResult>(
          '/niko.v1.NikoService/ApplyPreset',
          ($0.PresetRequest value) => value.writeToBuffer(),
          $0.PresetResult.fromBuffer);
  static final _$listRuleSets = $grpc.ClientMethod<$0.Empty, $0.RuleSetList>(
      '/niko.v1.NikoService/ListRuleSets',
      ($0.Empty value) => value.writeToBuffer(),
      $0.RuleSetList.fromBuffer);
  static final _$updateRuleSets =
      $grpc.ClientMethod<$0.RuleSetRequest, $0.TaskProgress>(
          '/niko.v1.NikoService/UpdateRuleSets',
          ($0.RuleSetRequest value) => value.writeToBuffer(),
          $0.TaskProgress.fromBuffer);
  static final _$testProfiles =
      $grpc.ClientMethod<$0.TestRequest, $0.TaskProgress>(
          '/niko.v1.NikoService/TestProfiles',
          ($0.TestRequest value) => value.writeToBuffer(),
          $0.TaskProgress.fromBuffer);
  static final _$ping = $grpc.ClientMethod<$0.PingRequest, $0.PingReply>(
      '/niko.v1.NikoService/Ping',
      ($0.PingRequest value) => value.writeToBuffer(),
      $0.PingReply.fromBuffer);
  static final _$trace = $grpc.ClientMethod<$0.TraceRequest, $0.TraceReply>(
      '/niko.v1.NikoService/Trace',
      ($0.TraceRequest value) => value.writeToBuffer(),
      $0.TraceReply.fromBuffer);
  static final _$testConnection =
      $grpc.ClientMethod<$0.Empty, $0.ConnectionTest>(
          '/niko.v1.NikoService/TestConnection',
          ($0.Empty value) => value.writeToBuffer(),
          $0.ConnectionTest.fromBuffer);
  static final _$exitAddress =
      $grpc.ClientMethod<$0.ExitAddressRequest, $0.ExitAddressReply>(
          '/niko.v1.NikoService/ExitAddress',
          ($0.ExitAddressRequest value) => value.writeToBuffer(),
          $0.ExitAddressReply.fromBuffer);
  static final _$checkNode = $grpc.ClientMethod<$0.NodeId, $0.NodeCheck>(
      '/niko.v1.NikoService/CheckNode',
      ($0.NodeId value) => value.writeToBuffer(),
      $0.NodeCheck.fromBuffer);
  static final _$clearTraffic = $grpc.ClientMethod<$0.GroupId, $0.Empty>(
      '/niko.v1.NikoService/ClearTraffic',
      ($0.GroupId value) => value.writeToBuffer(),
      $0.Empty.fromBuffer);
}

@$pb.GrpcServiceName('niko.v1.NikoService')
abstract class NikoServiceBase extends $grpc.Service {
  $core.String get $name => 'niko.v1.NikoService';

  NikoServiceBase() {
    $addMethod($grpc.ServiceMethod<$0.GetInfoRequest, $0.Info>(
        'GetInfo',
        getInfo_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.GetInfoRequest.fromBuffer(value),
        ($0.Info value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.RouteTestRequest, $0.RouteTestResult>(
        'RouteTest',
        routeTest_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.RouteTestRequest.fromBuffer(value),
        ($0.RouteTestResult value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.WatchRequest, $0.Change>(
        'Watch',
        watch_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.WatchRequest.fromBuffer(value),
        ($0.Change value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.GroupList>(
        'ListGroups',
        listGroups_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.GroupList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ListProfilesRequest, $0.ProfileList>(
        'ListProfiles',
        listProfiles_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.ListProfilesRequest.fromBuffer(value),
        ($0.ProfileList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ProfileId, $0.Profile>(
        'GetProfile',
        getProfile_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ProfileId.fromBuffer(value),
        ($0.Profile value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Profile, $0.Profile>(
        'SaveProfile',
        saveProfile_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Profile.fromBuffer(value),
        ($0.Profile value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ProfileIds, $0.Empty>(
        'DeleteProfiles',
        deleteProfiles_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ProfileIds.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.MoveRequest, $0.Empty>(
        'MoveProfiles',
        moveProfiles_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.MoveRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Group, $0.Group>(
        'SaveGroup',
        saveGroup_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Group.fromBuffer(value),
        ($0.Group value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.GroupId, $0.Empty>(
        'DeleteGroup',
        deleteGroup_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.GroupId.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ProfileId, $0.Empty>(
        'Select',
        select_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ProfileId.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.ProfileId>(
        'GetSelected',
        getSelected_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.ProfileId value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ProfileId, $0.ShareLink>(
        'ShareProfile',
        shareProfile_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ProfileId.fromBuffer(value),
        ($0.ShareLink value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ProfileId, $0.ExportedConfig>(
        'ExportConfig',
        exportConfig_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ProfileId.fromBuffer(value),
        ($0.ExportedConfig value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConnectRequest, $0.Empty>(
        'Connect',
        connect_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConnectRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.Settings>(
        'GetSettings',
        getSettings_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.Settings value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SettingsUpdate, $0.Settings>(
        'UpdateSettings',
        updateSettings_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SettingsUpdate.fromBuffer(value),
        ($0.Settings value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ImportInput, $0.ImportPreview>(
        'Recognize',
        recognize_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ImportInput.fromBuffer(value),
        ($0.ImportPreview value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ImportRequest, $0.TaskProgress>(
        'Import',
        import_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.ImportRequest.fromBuffer(value),
        ($0.TaskProgress value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.RefreshRequest, $0.TaskProgress>(
        'Refresh',
        refresh_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.RefreshRequest.fromBuffer(value),
        ($0.TaskProgress value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.NodeList>(
        'ListNodes',
        listNodes_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.NodeList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.NodeId, $0.Empty>(
        'DeleteNode',
        deleteNode_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.NodeId.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.NodeLanRequest, $0.Empty>(
        'ShowOnNodeLan',
        showOnNodeLan_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.NodeLanRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.HomeNetworks>(
        'GetHomeNetworks',
        getHomeNetworks_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.HomeNetworks value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.HomeNetwork, $0.HomeNetworks>(
        'TrustHomeNetwork',
        trustHomeNetwork_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.HomeNetwork.fromBuffer(value),
        ($0.HomeNetworks value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.HomeNetworkKey, $0.HomeNetworks>(
        'ForgetHomeNetwork',
        forgetHomeNetwork_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.HomeNetworkKey.fromBuffer(value),
        ($0.HomeNetworks value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.NodeId, $0.NodeRules>(
        'GetNodeRules',
        getNodeRules_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.NodeId.fromBuffer(value),
        ($0.NodeRules value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.Empty>(
        'CheckNodeRules',
        checkNodeRules_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.NodeAdminRequest, $0.NodeAdminReply>(
        'NodeAdminCall',
        nodeAdminCall_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.NodeAdminRequest.fromBuffer(value),
        ($0.NodeAdminReply value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.UpdateRequest, $0.Update>(
        'CheckUpdate',
        checkUpdate_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.UpdateRequest.fromBuffer(value),
        ($0.Update value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.UpdateRequest, $0.UpdateChunk>(
        'FetchUpdate',
        fetchUpdate_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.UpdateRequest.fromBuffer(value),
        ($0.UpdateChunk value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.RuleList>(
        'ListRules',
        listRules_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.RuleList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Rule, $0.Rule>(
        'SaveRule',
        saveRule_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Rule.fromBuffer(value),
        ($0.Rule value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.RuleIds, $0.Empty>(
        'DeleteRules',
        deleteRules_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.RuleIds.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.MoveRulesRequest, $0.Empty>(
        'MoveRules',
        moveRules_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.MoveRulesRequest.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.PresetRequest, $0.PresetResult>(
        'ApplyPreset',
        applyPreset_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.PresetRequest.fromBuffer(value),
        ($0.PresetResult value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.RuleSetList>(
        'ListRuleSets',
        listRuleSets_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.RuleSetList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.RuleSetRequest, $0.TaskProgress>(
        'UpdateRuleSets',
        updateRuleSets_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.RuleSetRequest.fromBuffer(value),
        ($0.TaskProgress value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.TestRequest, $0.TaskProgress>(
        'TestProfiles',
        testProfiles_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.TestRequest.fromBuffer(value),
        ($0.TaskProgress value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.PingRequest, $0.PingReply>(
        'Ping',
        ping_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.PingRequest.fromBuffer(value),
        ($0.PingReply value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.TraceRequest, $0.TraceReply>(
        'Trace',
        trace_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.TraceRequest.fromBuffer(value),
        ($0.TraceReply value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.Empty, $0.ConnectionTest>(
        'TestConnection',
        testConnection_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.Empty.fromBuffer(value),
        ($0.ConnectionTest value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ExitAddressRequest, $0.ExitAddressReply>(
        'ExitAddress',
        exitAddress_Pre,
        false,
        false,
        ($core.List<$core.int> value) =>
            $0.ExitAddressRequest.fromBuffer(value),
        ($0.ExitAddressReply value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.NodeId, $0.NodeCheck>(
        'CheckNode',
        checkNode_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.NodeId.fromBuffer(value),
        ($0.NodeCheck value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.GroupId, $0.Empty>(
        'ClearTraffic',
        clearTraffic_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.GroupId.fromBuffer(value),
        ($0.Empty value) => value.writeToBuffer()));
  }

  $async.Future<$0.Info> getInfo_Pre($grpc.ServiceCall $call,
      $async.Future<$0.GetInfoRequest> $request) async {
    return getInfo($call, await $request);
  }

  $async.Future<$0.Info> getInfo(
      $grpc.ServiceCall call, $0.GetInfoRequest request);

  $async.Future<$0.RouteTestResult> routeTest_Pre($grpc.ServiceCall $call,
      $async.Future<$0.RouteTestRequest> $request) async {
    return routeTest($call, await $request);
  }

  $async.Future<$0.RouteTestResult> routeTest(
      $grpc.ServiceCall call, $0.RouteTestRequest request);

  $async.Stream<$0.Change> watch_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.WatchRequest> $request) async* {
    yield* watch($call, await $request);
  }

  $async.Stream<$0.Change> watch(
      $grpc.ServiceCall call, $0.WatchRequest request);

  $async.Future<$0.GroupList> listGroups_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return listGroups($call, await $request);
  }

  $async.Future<$0.GroupList> listGroups(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.ProfileList> listProfiles_Pre($grpc.ServiceCall $call,
      $async.Future<$0.ListProfilesRequest> $request) async {
    return listProfiles($call, await $request);
  }

  $async.Future<$0.ProfileList> listProfiles(
      $grpc.ServiceCall call, $0.ListProfilesRequest request);

  $async.Future<$0.Profile> getProfile_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ProfileId> $request) async {
    return getProfile($call, await $request);
  }

  $async.Future<$0.Profile> getProfile(
      $grpc.ServiceCall call, $0.ProfileId request);

  $async.Future<$0.Profile> saveProfile_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Profile> $request) async {
    return saveProfile($call, await $request);
  }

  $async.Future<$0.Profile> saveProfile(
      $grpc.ServiceCall call, $0.Profile request);

  $async.Future<$0.Empty> deleteProfiles_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ProfileIds> $request) async {
    return deleteProfiles($call, await $request);
  }

  $async.Future<$0.Empty> deleteProfiles(
      $grpc.ServiceCall call, $0.ProfileIds request);

  $async.Future<$0.Empty> moveProfiles_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.MoveRequest> $request) async {
    return moveProfiles($call, await $request);
  }

  $async.Future<$0.Empty> moveProfiles(
      $grpc.ServiceCall call, $0.MoveRequest request);

  $async.Future<$0.Group> saveGroup_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Group> $request) async {
    return saveGroup($call, await $request);
  }

  $async.Future<$0.Group> saveGroup($grpc.ServiceCall call, $0.Group request);

  $async.Future<$0.Empty> deleteGroup_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.GroupId> $request) async {
    return deleteGroup($call, await $request);
  }

  $async.Future<$0.Empty> deleteGroup(
      $grpc.ServiceCall call, $0.GroupId request);

  $async.Future<$0.Empty> select_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ProfileId> $request) async {
    return select($call, await $request);
  }

  $async.Future<$0.Empty> select($grpc.ServiceCall call, $0.ProfileId request);

  $async.Future<$0.ProfileId> getSelected_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return getSelected($call, await $request);
  }

  $async.Future<$0.ProfileId> getSelected(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.ShareLink> shareProfile_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ProfileId> $request) async {
    return shareProfile($call, await $request);
  }

  $async.Future<$0.ShareLink> shareProfile(
      $grpc.ServiceCall call, $0.ProfileId request);

  $async.Future<$0.ExportedConfig> exportConfig_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ProfileId> $request) async {
    return exportConfig($call, await $request);
  }

  $async.Future<$0.ExportedConfig> exportConfig(
      $grpc.ServiceCall call, $0.ProfileId request);

  $async.Future<$0.Empty> connect_Pre($grpc.ServiceCall $call,
      $async.Future<$0.ConnectRequest> $request) async {
    return connect($call, await $request);
  }

  $async.Future<$0.Empty> connect(
      $grpc.ServiceCall call, $0.ConnectRequest request);

  $async.Future<$0.Settings> getSettings_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return getSettings($call, await $request);
  }

  $async.Future<$0.Settings> getSettings(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.Settings> updateSettings_Pre($grpc.ServiceCall $call,
      $async.Future<$0.SettingsUpdate> $request) async {
    return updateSettings($call, await $request);
  }

  $async.Future<$0.Settings> updateSettings(
      $grpc.ServiceCall call, $0.SettingsUpdate request);

  $async.Future<$0.ImportPreview> recognize_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ImportInput> $request) async {
    return recognize($call, await $request);
  }

  $async.Future<$0.ImportPreview> recognize(
      $grpc.ServiceCall call, $0.ImportInput request);

  $async.Stream<$0.TaskProgress> import_Pre($grpc.ServiceCall $call,
      $async.Future<$0.ImportRequest> $request) async* {
    yield* import($call, await $request);
  }

  $async.Stream<$0.TaskProgress> import(
      $grpc.ServiceCall call, $0.ImportRequest request);

  $async.Stream<$0.TaskProgress> refresh_Pre($grpc.ServiceCall $call,
      $async.Future<$0.RefreshRequest> $request) async* {
    yield* refresh($call, await $request);
  }

  $async.Stream<$0.TaskProgress> refresh(
      $grpc.ServiceCall call, $0.RefreshRequest request);

  $async.Future<$0.NodeList> listNodes_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return listNodes($call, await $request);
  }

  $async.Future<$0.NodeList> listNodes(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.Empty> deleteNode_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.NodeId> $request) async {
    return deleteNode($call, await $request);
  }

  $async.Future<$0.Empty> deleteNode($grpc.ServiceCall call, $0.NodeId request);

  $async.Future<$0.Empty> showOnNodeLan_Pre($grpc.ServiceCall $call,
      $async.Future<$0.NodeLanRequest> $request) async {
    return showOnNodeLan($call, await $request);
  }

  $async.Future<$0.Empty> showOnNodeLan(
      $grpc.ServiceCall call, $0.NodeLanRequest request);

  $async.Future<$0.HomeNetworks> getHomeNetworks_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return getHomeNetworks($call, await $request);
  }

  $async.Future<$0.HomeNetworks> getHomeNetworks(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.HomeNetworks> trustHomeNetwork_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.HomeNetwork> $request) async {
    return trustHomeNetwork($call, await $request);
  }

  $async.Future<$0.HomeNetworks> trustHomeNetwork(
      $grpc.ServiceCall call, $0.HomeNetwork request);

  $async.Future<$0.HomeNetworks> forgetHomeNetwork_Pre($grpc.ServiceCall $call,
      $async.Future<$0.HomeNetworkKey> $request) async {
    return forgetHomeNetwork($call, await $request);
  }

  $async.Future<$0.HomeNetworks> forgetHomeNetwork(
      $grpc.ServiceCall call, $0.HomeNetworkKey request);

  $async.Future<$0.NodeRules> getNodeRules_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.NodeId> $request) async {
    return getNodeRules($call, await $request);
  }

  $async.Future<$0.NodeRules> getNodeRules(
      $grpc.ServiceCall call, $0.NodeId request);

  $async.Future<$0.Empty> checkNodeRules_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return checkNodeRules($call, await $request);
  }

  $async.Future<$0.Empty> checkNodeRules(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.NodeAdminReply> nodeAdminCall_Pre($grpc.ServiceCall $call,
      $async.Future<$0.NodeAdminRequest> $request) async {
    return nodeAdminCall($call, await $request);
  }

  $async.Future<$0.NodeAdminReply> nodeAdminCall(
      $grpc.ServiceCall call, $0.NodeAdminRequest request);

  $async.Future<$0.Update> checkUpdate_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.UpdateRequest> $request) async {
    return checkUpdate($call, await $request);
  }

  $async.Future<$0.Update> checkUpdate(
      $grpc.ServiceCall call, $0.UpdateRequest request);

  $async.Stream<$0.UpdateChunk> fetchUpdate_Pre($grpc.ServiceCall $call,
      $async.Future<$0.UpdateRequest> $request) async* {
    yield* fetchUpdate($call, await $request);
  }

  $async.Stream<$0.UpdateChunk> fetchUpdate(
      $grpc.ServiceCall call, $0.UpdateRequest request);

  $async.Future<$0.RuleList> listRules_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return listRules($call, await $request);
  }

  $async.Future<$0.RuleList> listRules(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.Rule> saveRule_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Rule> $request) async {
    return saveRule($call, await $request);
  }

  $async.Future<$0.Rule> saveRule($grpc.ServiceCall call, $0.Rule request);

  $async.Future<$0.Empty> deleteRules_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.RuleIds> $request) async {
    return deleteRules($call, await $request);
  }

  $async.Future<$0.Empty> deleteRules(
      $grpc.ServiceCall call, $0.RuleIds request);

  $async.Future<$0.Empty> moveRules_Pre($grpc.ServiceCall $call,
      $async.Future<$0.MoveRulesRequest> $request) async {
    return moveRules($call, await $request);
  }

  $async.Future<$0.Empty> moveRules(
      $grpc.ServiceCall call, $0.MoveRulesRequest request);

  $async.Future<$0.PresetResult> applyPreset_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.PresetRequest> $request) async {
    return applyPreset($call, await $request);
  }

  $async.Future<$0.PresetResult> applyPreset(
      $grpc.ServiceCall call, $0.PresetRequest request);

  $async.Future<$0.RuleSetList> listRuleSets_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return listRuleSets($call, await $request);
  }

  $async.Future<$0.RuleSetList> listRuleSets(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Stream<$0.TaskProgress> updateRuleSets_Pre($grpc.ServiceCall $call,
      $async.Future<$0.RuleSetRequest> $request) async* {
    yield* updateRuleSets($call, await $request);
  }

  $async.Stream<$0.TaskProgress> updateRuleSets(
      $grpc.ServiceCall call, $0.RuleSetRequest request);

  $async.Stream<$0.TaskProgress> testProfiles_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.TestRequest> $request) async* {
    yield* testProfiles($call, await $request);
  }

  $async.Stream<$0.TaskProgress> testProfiles(
      $grpc.ServiceCall call, $0.TestRequest request);

  $async.Stream<$0.PingReply> ping_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.PingRequest> $request) async* {
    yield* ping($call, await $request);
  }

  $async.Stream<$0.PingReply> ping(
      $grpc.ServiceCall call, $0.PingRequest request);

  $async.Stream<$0.TraceReply> trace_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.TraceRequest> $request) async* {
    yield* trace($call, await $request);
  }

  $async.Stream<$0.TraceReply> trace(
      $grpc.ServiceCall call, $0.TraceRequest request);

  $async.Future<$0.ConnectionTest> testConnection_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.Empty> $request) async {
    return testConnection($call, await $request);
  }

  $async.Future<$0.ConnectionTest> testConnection(
      $grpc.ServiceCall call, $0.Empty request);

  $async.Future<$0.ExitAddressReply> exitAddress_Pre($grpc.ServiceCall $call,
      $async.Future<$0.ExitAddressRequest> $request) async {
    return exitAddress($call, await $request);
  }

  $async.Future<$0.ExitAddressReply> exitAddress(
      $grpc.ServiceCall call, $0.ExitAddressRequest request);

  $async.Stream<$0.NodeCheck> checkNode_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.NodeId> $request) async* {
    yield* checkNode($call, await $request);
  }

  $async.Stream<$0.NodeCheck> checkNode(
      $grpc.ServiceCall call, $0.NodeId request);

  $async.Future<$0.Empty> clearTraffic_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.GroupId> $request) async {
    return clearTraffic($call, await $request);
  }

  $async.Future<$0.Empty> clearTraffic(
      $grpc.ServiceCall call, $0.GroupId request);
}
