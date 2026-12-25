// This is a generated file - do not edit.
//
// Generated from niko/v1/niko_service.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class NodeWay_UdpMiss extends $pb.ProtobufEnum {
  static const NodeWay_UdpMiss MEASURED =
      NodeWay_UdpMiss._(0, _omitEnumNames ? '' : 'MEASURED');
  static const NodeWay_UdpMiss NOT_OPENED =
      NodeWay_UdpMiss._(1, _omitEnumNames ? '' : 'NOT_OPENED');
  static const NodeWay_UdpMiss BUSY =
      NodeWay_UdpMiss._(2, _omitEnumNames ? '' : 'BUSY');
  static const NodeWay_UdpMiss SPENT =
      NodeWay_UdpMiss._(3, _omitEnumNames ? '' : 'SPENT');

  static const $core.List<NodeWay_UdpMiss> values = <NodeWay_UdpMiss>[
    MEASURED,
    NOT_OPENED,
    BUSY,
    SPENT,
  ];

  static final $core.List<NodeWay_UdpMiss?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static NodeWay_UdpMiss? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const NodeWay_UdpMiss._(super.value, super.name);
}

class NodeChannel_Skip extends $pb.ProtobufEnum {
  static const NodeChannel_Skip NOT_SKIPPED =
      NodeChannel_Skip._(0, _omitEnumNames ? '' : 'NOT_SKIPPED');

  /// a core runs, and may hold the profile's Yggdrasil key: a second core would take it away
  static const NodeChannel_Skip KEY_IN_USE =
      NodeChannel_Skip._(1, _omitEnumNames ? '' : 'KEY_IN_USE');

  /// the node measures for another request of the device, or the day's volume is spent
  static const NodeChannel_Skip NODE_BUSY =
      NodeChannel_Skip._(2, _omitEnumNames ? '' : 'NODE_BUSY');

  static const $core.List<NodeChannel_Skip> values = <NodeChannel_Skip>[
    NOT_SKIPPED,
    KEY_IN_USE,
    NODE_BUSY,
  ];

  static final $core.List<NodeChannel_Skip?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static NodeChannel_Skip? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const NodeChannel_Skip._(super.value, super.name);
}

/// how this copy of the window was installed: which of the release's files is its update
class UpdateRequest_Kind extends $pb.ProtobufEnum {
  static const UpdateRequest_Kind KIND_UNSPECIFIED =
      UpdateRequest_Kind._(0, _omitEnumNames ? '' : 'KIND_UNSPECIFIED');
  static const UpdateRequest_Kind WINDOWS_SETUP =
      UpdateRequest_Kind._(1, _omitEnumNames ? '' : 'WINDOWS_SETUP');
  static const UpdateRequest_Kind WINDOWS_PORTABLE =
      UpdateRequest_Kind._(2, _omitEnumNames ? '' : 'WINDOWS_PORTABLE');
  static const UpdateRequest_Kind DEB =
      UpdateRequest_Kind._(3, _omitEnumNames ? '' : 'DEB');

  static const $core.List<UpdateRequest_Kind> values = <UpdateRequest_Kind>[
    KIND_UNSPECIFIED,
    WINDOWS_SETUP,
    WINDOWS_PORTABLE,
    DEB,
  ];

  static final $core.List<UpdateRequest_Kind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static UpdateRequest_Kind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const UpdateRequest_Kind._(super.value, super.name);
}

class PingProbe_Outcome extends $pb.ProtobufEnum {
  static const PingProbe_Outcome OUTCOME_UNSPECIFIED =
      PingProbe_Outcome._(0, _omitEnumNames ? '' : 'OUTCOME_UNSPECIFIED');

  /// an echo reply
  static const PingProbe_Outcome REPLY =
      PingProbe_Outcome._(1, _omitEnumNames ? '' : 'REPLY');

  /// no answer within the timeout
  static const PingProbe_Outcome TIMEOUT =
      PingProbe_Outcome._(2, _omitEnumNames ? '' : 'TIMEOUT');

  /// destination unreachable, with the ICMP code as it came (IPv4 13 and IPv6 1: prohibited, a raycontrol node's
  /// answer for an address it does not ping)
  static const PingProbe_Outcome UNREACHABLE =
      PingProbe_Outcome._(3, _omitEnumNames ? '' : 'UNREACHABLE');

  /// time exceeded on the way
  static const PingProbe_Outcome TIME_EXCEEDED =
      PingProbe_Outcome._(4, _omitEnumNames ? '' : 'TIME_EXCEEDED');

  /// the echo is larger than the way takes: mtu says the largest packet that passes
  static const PingProbe_Outcome TOO_BIG =
      PingProbe_Outcome._(5, _omitEnumNames ? '' : 'TOO_BIG');

  static const $core.List<PingProbe_Outcome> values = <PingProbe_Outcome>[
    OUTCOME_UNSPECIFIED,
    REPLY,
    TIMEOUT,
    UNREACHABLE,
    TIME_EXCEEDED,
    TOO_BIG,
  ];

  static final $core.List<PingProbe_Outcome?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static PingProbe_Outcome? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PingProbe_Outcome._(super.value, super.name);
}

/// How the profile shows its node, which is hop 0.
class TraceStart_Node extends $pb.ProtobufEnum {
  /// no node: the outbound sends from this computer (direct, in a config of the user's own): hop 1 is the first
  /// router from here and there is no hop 0
  static const TraceStart_Node NODE_NONE =
      TraceStart_Node._(0, _omitEnumNames ? '' : 'NODE_NONE');

  /// the node sends the echoes itself, with the hop limit asked (a naive profile, raycontrol icmp-v1): hop 1 is
  /// its gateway. Hop 0 is timed by an echo to loopback each round, which the node refuses at once without sending
  /// anything (icmp-v1 §2, "prohibited"): the tunnel's round trip and nothing else
  static const TraceStart_Node NODE_SENDS =
      TraceStart_Node._(1, _omitEnumNames ? '' : 'NODE_SENDS');

  /// the tunnel carries whole IP packets and its far end routes them (WireGuard): it answers the hop limit 1
  /// itself, which is hop 0, and hop 1 is the hop limit 2
  static const TraceStart_Node NODE_ROUTES =
      TraceStart_Node._(2, _omitEnumNames ? '' : 'NODE_ROUTES');

  static const $core.List<TraceStart_Node> values = <TraceStart_Node>[
    NODE_NONE,
    NODE_SENDS,
    NODE_ROUTES,
  ];

  static final $core.List<TraceStart_Node?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static TraceStart_Node? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TraceStart_Node._(super.value, super.name);
}

/// How the way ended.
class TraceSummary_End extends $pb.ProtobufEnum {
  /// not reached: no answer of the destination's within max_hops, or behind the hops that keep silent
  static const TraceSummary_End END_NONE =
      TraceSummary_End._(0, _omitEnumNames ? '' : 'END_NONE');

  /// the destination answered at the last hop
  static const TraceSummary_End END_DESTINATION =
      TraceSummary_End._(1, _omitEnumNames ? '' : 'END_DESTINATION');

  /// a router said destination unreachable: the last hop is the one it did not pass the probe on to, one behind
  /// where that router answered "time exceeded" (where it never did, the hop of the probe it refused)
  /// (a node that sends the echoes itself answers for the address itself: that ends the way at hop 0)
  static const TraceSummary_End END_UNREACHABLE =
      TraceSummary_End._(2, _omitEnumNames ? '' : 'END_UNREACHABLE');

  /// a router said the echo is too big: the last hop, as with unreachable
  static const TraceSummary_End END_TOO_BIG =
      TraceSummary_End._(3, _omitEnumNames ? '' : 'END_TOO_BIG');

  /// not sent: an address a naive node does not ping is refused before the start (INVALID_ARGUMENT, as Ping
  /// refuses it). A daemon of 1.69.3's test builds sent this for it after the start, with no hops and no probe
  static const TraceSummary_End END_PROHIBITED =
      TraceSummary_End._(4, _omitEnumNames ? '' : 'END_PROHIBITED');

  static const $core.List<TraceSummary_End> values = <TraceSummary_End>[
    END_NONE,
    END_DESTINATION,
    END_UNREACHABLE,
    END_TOO_BIG,
    END_PROHIBITED,
  ];

  static final $core.List<TraceSummary_End?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static TraceSummary_End? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TraceSummary_End._(super.value, super.name);
}

class Change_Kind extends $pb.ProtobufEnum {
  static const Change_Kind KIND_UNSPECIFIED =
      Change_Kind._(0, _omitEnumNames ? '' : 'KIND_UNSPECIFIED');
  static const Change_Kind PROFILES =
      Change_Kind._(1, _omitEnumNames ? '' : 'PROFILES');
  static const Change_Kind GROUPS =
      Change_Kind._(2, _omitEnumNames ? '' : 'GROUPS');
  static const Change_Kind NODES =
      Change_Kind._(3, _omitEnumNames ? '' : 'NODES');
  static const Change_Kind RULES =
      Change_Kind._(4, _omitEnumNames ? '' : 'RULES');
  static const Change_Kind RULE_SETS =
      Change_Kind._(5, _omitEnumNames ? '' : 'RULE_SETS');
  static const Change_Kind SETTINGS =
      Change_Kind._(6, _omitEnumNames ? '' : 'SETTINGS');
  static const Change_Kind TESTS =
      Change_Kind._(7, _omitEnumNames ? '' : 'TESTS');
  static const Change_Kind SELECTED =
      Change_Kind._(8, _omitEnumNames ? '' : 'SELECTED');
  static const Change_Kind TASK =
      Change_Kind._(9, _omitEnumNames ? '' : 'TASK');

  /// the nodes' enforced rules or their lists (GetNodeRules)
  static const Change_Kind NODE_RULES =
      Change_Kind._(10, _omitEnumNames ? '' : 'NODE_RULES');

  /// Info.connection, changed by the daemon itself: the group's choice moved to another of its profiles, or the
  /// daemon to another profile of the node (raycontrol_auto_switch)
  static const Change_Kind CONNECTION =
      Change_Kind._(11, _omitEnumNames ? '' : 'CONNECTION');

  /// the traffic of these profiles grew, told every ten seconds at most, or was forgotten (ClearTraffic)
  static const Change_Kind TRAFFIC =
      Change_Kind._(12, _omitEnumNames ? '' : 'TRAFFIC');

  static const $core.List<Change_Kind> values = <Change_Kind>[
    KIND_UNSPECIFIED,
    PROFILES,
    GROUPS,
    NODES,
    RULES,
    RULE_SETS,
    SETTINGS,
    TESTS,
    SELECTED,
    TASK,
    NODE_RULES,
    CONNECTION,
    TRAFFIC,
  ];

  static final $core.List<Change_Kind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 12);
  static Change_Kind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Change_Kind._(super.value, super.name);
}

class Group_Type extends $pb.ProtobufEnum {
  static const Group_Type BASIC =
      Group_Type._(0, _omitEnumNames ? '' : 'BASIC');
  static const Group_Type SUBSCRIPTION =
      Group_Type._(1, _omitEnumNames ? '' : 'SUBSCRIPTION');

  static const $core.List<Group_Type> values = <Group_Type>[
    BASIC,
    SUBSCRIPTION,
  ];

  static final $core.List<Group_Type?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static Group_Type? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Group_Type._(super.value, super.name);
}

class TestRequest_Mode extends $pb.ProtobufEnum {
  /// the time to connect to the profile's server
  static const TestRequest_Mode TCP_PING =
      TestRequest_Mode._(0, _omitEnumNames ? '' : 'TCP_PING');

  /// a request through a core of the profile's: the daemon's owner's alone
  static const TestRequest_Mode URL_TEST =
      TestRequest_Mode._(1, _omitEnumNames ? '' : 'URL_TEST');

  static const $core.List<TestRequest_Mode> values = <TestRequest_Mode>[
    TCP_PING,
    URL_TEST,
  ];

  static final $core.List<TestRequest_Mode?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static TestRequest_Mode? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TestRequest_Mode._(super.value, super.name);
}

class ProfileTest_Status extends $pb.ProtobufEnum {
  /// not tested: a step of a test that left it out (why in error), its last result kept
  static const ProfileTest_Status UNTESTED =
      ProfileTest_Status._(0, _omitEnumNames ? '' : 'UNTESTED');

  /// it answered, in ping_ms
  static const ProfileTest_Status AVAILABLE =
      ProfileTest_Status._(1, _omitEnumNames ? '' : 'AVAILABLE');

  /// no connection: a timeout, refused, no route, no such domain; or a plugin's profile
  static const ProfileTest_Status UNREACHABLE =
      ProfileTest_Status._(2, _omitEnumNames ? '' : 'UNREACHABLE');

  /// another error, in error
  static const ProfileTest_Status FAILED =
      ProfileTest_Status._(3, _omitEnumNames ? '' : 'FAILED');

  static const $core.List<ProfileTest_Status> values = <ProfileTest_Status>[
    UNTESTED,
    AVAILABLE,
    UNREACHABLE,
    FAILED,
  ];

  static final $core.List<ProfileTest_Status?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static ProfileTest_Status? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ProfileTest_Status._(super.value, super.name);
}

/// How the computer's traffic reaches the core (D-NAV-02).
class ConnectRequest_Mode extends $pb.ProtobufEnum {
  /// the local proxy; the default
  static const ConnectRequest_Mode PROXY =
      ConnectRequest_Mode._(0, _omitEnumNames ? '' : 'PROXY');

  /// the TUN: the system routes all traffic into it
  static const ConnectRequest_Mode VPN =
      ConnectRequest_Mode._(1, _omitEnumNames ? '' : 'VPN');

  static const $core.List<ConnectRequest_Mode> values = <ConnectRequest_Mode>[
    PROXY,
    VPN,
  ];

  static final $core.List<ConnectRequest_Mode?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static ConnectRequest_Mode? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ConnectRequest_Mode._(super.value, super.name);
}

class ImportPreview_Kind extends $pb.ProtobufEnum {
  static const ImportPreview_Kind NOTHING =
      ImportPreview_Kind._(0, _omitEnumNames ? '' : 'NOTHING');
  static const ImportPreview_Kind PROFILES =
      ImportPreview_Kind._(1, _omitEnumNames ? '' : 'PROFILES');
  static const ImportPreview_Kind SUBSCRIPTION =
      ImportPreview_Kind._(2, _omitEnumNames ? '' : 'SUBSCRIPTION');
  static const ImportPreview_Kind NODE =
      ImportPreview_Kind._(3, _omitEnumNames ? '' : 'NODE');

  static const $core.List<ImportPreview_Kind> values = <ImportPreview_Kind>[
    NOTHING,
    PROFILES,
    SUBSCRIPTION,
    NODE,
  ];

  static final $core.List<ImportPreview_Kind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static ImportPreview_Kind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ImportPreview_Kind._(super.value, super.name);
}

class PresetRequest_Preset extends $pb.ProtobufEnum {
  static const PresetRequest_Preset PRESET_UNSPECIFIED =
      PresetRequest_Preset._(0, _omitEnumNames ? '' : 'PRESET_UNSPECIFIED');

  /// blocked in Russia through the proxy, Russian services directly (runetfreedom's lists)
  static const PresetRequest_Preset RUSSIA =
      PresetRequest_Preset._(1, _omitEnumNames ? '' : 'RUSSIA');

  static const $core.List<PresetRequest_Preset> values = <PresetRequest_Preset>[
    PRESET_UNSPECIFIED,
    RUSSIA,
  ];

  static final $core.List<PresetRequest_Preset?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 1);
  static PresetRequest_Preset? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const PresetRequest_Preset._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
