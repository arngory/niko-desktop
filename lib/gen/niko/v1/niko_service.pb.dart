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

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import 'niko_service.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'niko_service.pbenum.dart';

enum NodeCheck_Step { way, channel, notSet }

/// A step of CheckNode.
class NodeCheck extends $pb.GeneratedMessage {
  factory NodeCheck({
    NodeWay? way,
    NodeChannel? channel,
  }) {
    final result = NodeCheck._();
    if (way != null) result.way = way;
    if (channel != null) result.channel = channel;
    return result;
  }

  NodeCheck._();

  factory NodeCheck.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeCheck()..mergeFromBuffer(data, registry);
  factory NodeCheck.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeCheck()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, NodeCheck_Step> _NodeCheck_StepByTag = {
    1: NodeCheck_Step.way,
    2: NodeCheck_Step.channel,
    0: NodeCheck_Step.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeCheck',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeCheck.$_createMessage)
    ..oo(0, [1, 2])
    ..aOM<NodeWay>(1, _omitFieldNames ? '' : 'way',
        subBuilder: NodeWay.$_createMessage)
    ..aOM<NodeChannel>(2, _omitFieldNames ? '' : 'channel',
        subBuilder: NodeChannel.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeCheck clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeCheck copyWith(void Function(NodeCheck) updates) =>
      super.copyWith((message) => updates(message as NodeCheck)) as NodeCheck;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeCheck() / NodeCheck.new instead')
  static NodeCheck create() => NodeCheck._();
  static $pb.GeneratedMessage $_createMessage() => NodeCheck._();
  @$core.override
  NodeCheck createEmptyInstance() => NodeCheck._();
  @$core.pragma('dart2js:noInline')
  static NodeCheck getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NodeCheck>(NodeCheck.$_createMessage);
  static NodeCheck? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  NodeCheck_Step whichStep() => _NodeCheck_StepByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  void clearStep() => $_clearField($_whichOneof(0));

  /// the way to the node; not sent for a node that answers no probes
  @$pb.TagNumber(1)
  NodeWay get way => $_getN(0);
  @$pb.TagNumber(1)
  set way(NodeWay value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasWay() => $_has(0);
  @$pb.TagNumber(1)
  void clearWay() => $_clearField(1);
  @$pb.TagNumber(1)
  NodeWay ensureWay() => $_ensure(0);

  @$pb.TagNumber(2)
  NodeChannel get channel => $_getN(1);
  @$pb.TagNumber(2)
  set channel(NodeChannel value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasChannel() => $_has(1);
  @$pb.TagNumber(2)
  void clearChannel() => $_clearField(2);
  @$pb.TagNumber(2)
  NodeChannel ensureChannel() => $_ensure(1);
}

class NodeWay extends $pb.GeneratedMessage {
  factory NodeWay({
    $core.String? carrier,
    $core.bool? udp,
    $core.int? udpMtu,
    NodeWay_UdpMiss? udpMiss,
    $core.String? error,
  }) {
    final result = NodeWay._();
    if (carrier != null) result.carrier = carrier;
    if (udp != null) result.udp = udp;
    if (udpMtu != null) result.udpMtu = udpMtu;
    if (udpMiss != null) result.udpMiss = udpMiss;
    if (error != null) result.error = error;
    return result;
  }

  NodeWay._();

  factory NodeWay.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeWay()..mergeFromBuffer(data, registry);
  factory NodeWay.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeWay()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeWay',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeWay.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'carrier')
    ..aOB(2, _omitFieldNames ? '' : 'udp')
    ..aI(3, _omitFieldNames ? '' : 'udpMtu')
    ..aE<NodeWay_UdpMiss>(4, _omitFieldNames ? '' : 'udpMiss',
        enumValues: NodeWay_UdpMiss.values)
    ..aOS(5, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeWay clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeWay copyWith(void Function(NodeWay) updates) =>
      super.copyWith((message) => updates(message as NodeWay)) as NodeWay;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeWay() / NodeWay.new instead')
  static NodeWay create() => NodeWay._();
  static $pb.GeneratedMessage $_createMessage() => NodeWay._();
  @$core.override
  NodeWay createEmptyInstance() => NodeWay._();
  @$core.pragma('dart2js:noInline')
  static NodeWay getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NodeWay>(NodeWay.$_createMessage);
  static NodeWay? _defaultInstance;

  /// the SPA carrier that opened the node's port: "udp" or "tcp"; "": no answer came over either
  @$pb.TagNumber(1)
  $core.String get carrier => $_getSZ(0);
  @$pb.TagNumber(1)
  set carrier($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCarrier() => $_has(0);
  @$pb.TagNumber(1)
  void clearCarrier() => $_clearField(1);

  /// the node echoes datagrams, so their size was asked for
  @$pb.TagNumber(2)
  $core.bool get udp => $_getBF(1);
  @$pb.TagNumber(2)
  set udp($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUdp() => $_has(1);
  @$pb.TagNumber(2)
  void clearUdp() => $_clearField(2);

  /// the largest UDP payload that came back, 0: none did. QUIC needs 1200
  @$pb.TagNumber(3)
  $core.int get udpMtu => $_getIZ(2);
  @$pb.TagNumber(3)
  set udpMtu($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUdpMtu() => $_has(2);
  @$pb.TagNumber(3)
  void clearUdpMtu() => $_clearField(3);

  /// the size was not measured, and why: another probe of the device runs (BUSY), the day's volume is spent (SPENT)
  @$pb.TagNumber(4)
  NodeWay_UdpMiss get udpMiss => $_getN(3);
  @$pb.TagNumber(4)
  set udpMiss(NodeWay_UdpMiss value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasUdpMiss() => $_has(3);
  @$pb.TagNumber(4)
  void clearUdpMiss() => $_clearField(4);

  /// the node was not asked, and why: its name was not found, no network. This and the channels' errors name no address
  @$pb.TagNumber(5)
  $core.String get error => $_getSZ(4);
  @$pb.TagNumber(5)
  set error($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasError() => $_has(4);
  @$pb.TagNumber(5)
  void clearError() => $_clearField(5);
}

class NodeChannel extends $pb.GeneratedMessage {
  factory NodeChannel({
    $fixnum.Int64? profileId,
    NodeChannel_Skip? skipped,
    $core.bool? atNode,
    $core.bool? tcpOk,
    $fixnum.Int64? kbps,
    $core.int? firstByteMs,
    $fixnum.Int64? stalledAt,
    $core.String? error,
    $core.bool? udp,
    $core.bool? udpOk,
    $core.double? udpLossPct,
    $core.double? udpRttMs,
    $core.String? udpError,
  }) {
    final result = NodeChannel._();
    if (profileId != null) result.profileId = profileId;
    if (skipped != null) result.skipped = skipped;
    if (atNode != null) result.atNode = atNode;
    if (tcpOk != null) result.tcpOk = tcpOk;
    if (kbps != null) result.kbps = kbps;
    if (firstByteMs != null) result.firstByteMs = firstByteMs;
    if (stalledAt != null) result.stalledAt = stalledAt;
    if (error != null) result.error = error;
    if (udp != null) result.udp = udp;
    if (udpOk != null) result.udpOk = udpOk;
    if (udpLossPct != null) result.udpLossPct = udpLossPct;
    if (udpRttMs != null) result.udpRttMs = udpRttMs;
    if (udpError != null) result.udpError = udpError;
    return result;
  }

  NodeChannel._();

  factory NodeChannel.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeChannel()..mergeFromBuffer(data, registry);
  factory NodeChannel.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeChannel()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeChannel',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeChannel.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'profileId')
    ..aE<NodeChannel_Skip>(2, _omitFieldNames ? '' : 'skipped',
        enumValues: NodeChannel_Skip.values)
    ..aOB(3, _omitFieldNames ? '' : 'atNode')
    ..aOB(4, _omitFieldNames ? '' : 'tcpOk')
    ..aInt64(5, _omitFieldNames ? '' : 'kbps')
    ..aI(6, _omitFieldNames ? '' : 'firstByteMs')
    ..aInt64(7, _omitFieldNames ? '' : 'stalledAt')
    ..aOS(8, _omitFieldNames ? '' : 'error')
    ..aOB(9, _omitFieldNames ? '' : 'udp')
    ..aOB(10, _omitFieldNames ? '' : 'udpOk')
    ..aD(11, _omitFieldNames ? '' : 'udpLossPct')
    ..aD(12, _omitFieldNames ? '' : 'udpRttMs')
    ..aOS(13, _omitFieldNames ? '' : 'udpError')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeChannel clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeChannel copyWith(void Function(NodeChannel) updates) =>
      super.copyWith((message) => updates(message as NodeChannel))
          as NodeChannel;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeChannel() / NodeChannel.new instead')
  static NodeChannel create() => NodeChannel._();
  static $pb.GeneratedMessage $_createMessage() => NodeChannel._();
  @$core.override
  NodeChannel createEmptyInstance() => NodeChannel._();
  @$core.pragma('dart2js:noInline')
  static NodeChannel getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NodeChannel>(
          NodeChannel.$_createMessage);
  static NodeChannel? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get profileId => $_getI64(0);
  @$pb.TagNumber(1)
  set profileId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasProfileId() => $_has(0);
  @$pb.TagNumber(1)
  void clearProfileId() => $_clearField(1);

  /// not measured, and why
  @$pb.TagNumber(2)
  NodeChannel_Skip get skipped => $_getN(1);
  @$pb.TagNumber(2)
  set skipped(NodeChannel_Skip value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasSkipped() => $_has(1);
  @$pb.TagNumber(2)
  void clearSkipped() => $_clearField(2);

  /// measured at the node itself, not at the services outside
  @$pb.TagNumber(3)
  $core.bool get atNode => $_getBF(2);
  @$pb.TagNumber(3)
  set atNode($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAtNode() => $_has(2);
  @$pb.TagNumber(3)
  void clearAtNode() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get tcpOk => $_getBF(3);
  @$pb.TagNumber(4)
  set tcpOk($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasTcpOk() => $_has(3);
  @$pb.TagNumber(4)
  void clearTcpOk() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get kbps => $_getI64(4);
  @$pb.TagNumber(5)
  set kbps($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasKbps() => $_has(4);
  @$pb.TagNumber(5)
  void clearKbps() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get firstByteMs => $_getIZ(5);
  @$pb.TagNumber(6)
  set firstByteMs($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasFirstByteMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearFirstByteMs() => $_clearField(6);

  /// the bytes after which the download stalled; -1: it did not
  @$pb.TagNumber(7)
  $fixnum.Int64 get stalledAt => $_getI64(6);
  @$pb.TagNumber(7)
  set stalledAt($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasStalledAt() => $_has(6);
  @$pb.TagNumber(7)
  void clearStalledAt() => $_clearField(7);

  /// why the download, or the profile itself, did not work
  @$pb.TagNumber(8)
  $core.String get error => $_getSZ(7);
  @$pb.TagNumber(8)
  set error($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasError() => $_has(7);
  @$pb.TagNumber(8)
  void clearError() => $_clearField(8);

  /// UDP was asked for through the profile
  @$pb.TagNumber(9)
  $core.bool get udp => $_getBF(8);
  @$pb.TagNumber(9)
  set udp($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasUdp() => $_has(8);
  @$pb.TagNumber(9)
  void clearUdp() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.bool get udpOk => $_getBF(9);
  @$pb.TagNumber(10)
  set udpOk($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasUdpOk() => $_has(9);
  @$pb.TagNumber(10)
  void clearUdpOk() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.double get udpLossPct => $_getN(10);
  @$pb.TagNumber(11)
  set udpLossPct($core.double value) => $_setDouble(10, value);
  @$pb.TagNumber(11)
  $core.bool hasUdpLossPct() => $_has(10);
  @$pb.TagNumber(11)
  void clearUdpLossPct() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.double get udpRttMs => $_getN(11);
  @$pb.TagNumber(12)
  set udpRttMs($core.double value) => $_setDouble(11, value);
  @$pb.TagNumber(12)
  $core.bool hasUdpRttMs() => $_has(11);
  @$pb.TagNumber(12)
  void clearUdpRttMs() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get udpError => $_getSZ(12);
  @$pb.TagNumber(13)
  set udpError($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasUdpError() => $_has(12);
  @$pb.TagNumber(13)
  void clearUdpError() => $_clearField(13);
}

class Empty extends $pb.GeneratedMessage {
  factory Empty() => Empty._();

  Empty._();

  factory Empty.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Empty()..mergeFromBuffer(data, registry);
  factory Empty.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Empty()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Empty',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Empty.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Empty clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Empty copyWith(void Function(Empty) updates) =>
      super.copyWith((message) => updates(message as Empty)) as Empty;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Empty() / Empty.new instead')
  static Empty create() => Empty._();
  static $pb.GeneratedMessage $_createMessage() => Empty._();
  @$core.override
  Empty createEmptyInstance() => Empty._();
  @$core.pragma('dart2js:noInline')
  static Empty getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Empty>(Empty.$_createMessage);
  static Empty? _defaultInstance;
}

class GetInfoRequest extends $pb.GeneratedMessage {
  factory GetInfoRequest() => GetInfoRequest._();

  GetInfoRequest._();

  factory GetInfoRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetInfoRequest()..mergeFromBuffer(data, registry);
  factory GetInfoRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GetInfoRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GetInfoRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: GetInfoRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetInfoRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GetInfoRequest copyWith(void Function(GetInfoRequest) updates) =>
      super.copyWith((message) => updates(message as GetInfoRequest))
          as GetInfoRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GetInfoRequest() / GetInfoRequest.new instead')
  static GetInfoRequest create() => GetInfoRequest._();
  static $pb.GeneratedMessage $_createMessage() => GetInfoRequest._();
  @$core.override
  GetInfoRequest createEmptyInstance() => GetInfoRequest._();
  @$core.pragma('dart2js:noInline')
  static GetInfoRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GetInfoRequest>(
          GetInfoRequest.$_createMessage);
  static GetInfoRequest? _defaultInstance;
}

class Info extends $pb.GeneratedMessage {
  factory Info({
    $core.String? nikoVersion,
    $core.String? coreVersion,
    $core.int? storeSchema,
    $core.int? api,
    Connection? connection,
    $core.bool? private,
  }) {
    final result = Info._();
    if (nikoVersion != null) result.nikoVersion = nikoVersion;
    if (coreVersion != null) result.coreVersion = coreVersion;
    if (storeSchema != null) result.storeSchema = storeSchema;
    if (api != null) result.api = api;
    if (connection != null) result.connection = connection;
    if (private != null) result.private = private;
    return result;
  }

  Info._();

  factory Info.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Info()..mergeFromBuffer(data, registry);
  factory Info.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Info()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Info',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Info.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'nikoVersion')
    ..aOS(2, _omitFieldNames ? '' : 'coreVersion')
    ..aI(3, _omitFieldNames ? '' : 'storeSchema')
    ..aI(4, _omitFieldNames ? '' : 'api')
    ..aOM<Connection>(5, _omitFieldNames ? '' : 'connection',
        subBuilder: Connection.$_createMessage)
    ..aOB(6, _omitFieldNames ? '' : 'private')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Info clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Info copyWith(void Function(Info) updates) =>
      super.copyWith((message) => updates(message as Info)) as Info;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Info() / Info.new instead')
  static Info create() => Info._();
  static $pb.GeneratedMessage $_createMessage() => Info._();
  @$core.override
  Info createEmptyInstance() => Info._();
  @$core.pragma('dart2js:noInline')
  static Info getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Info>(Info.$_createMessage);
  static Info? _defaultInstance;

  /// Niko's version, as its build names it
  @$pb.TagNumber(1)
  $core.String get nikoVersion => $_getSZ(0);
  @$pb.TagNumber(1)
  set nikoVersion($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNikoVersion() => $_has(0);
  @$pb.TagNumber(1)
  void clearNikoVersion() => $_clearField(1);

  /// the core's version
  @$pb.TagNumber(2)
  $core.String get coreVersion => $_getSZ(1);
  @$pb.TagNumber(2)
  set coreVersion($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCoreVersion() => $_has(1);
  @$pb.TagNumber(2)
  void clearCoreVersion() => $_clearField(2);

  /// the schema of the daemon's store (nikostore's); 0: a daemon without one
  @$pb.TagNumber(3)
  $core.int get storeSchema => $_getIZ(2);
  @$pb.TagNumber(3)
  set storeSchema($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasStoreSchema() => $_has(2);
  @$pb.TagNumber(3)
  void clearStoreSchema() => $_clearField(3);

  /// the version of this API: what the window may ask. 2: the store, Watch and the import; 3: Select and GetSelected;
  /// 4: ShareProfile; 5: Connect; 6: Connect's mode, the config a computer's; 7: the computer's settings, Connect
  /// with them; 8: the programs through Niko; 9: subscriptions (Group.subscription, Refresh, their import); 10: the
  /// route rules, the Russian preset and the rule-sets (ListRules…UpdateRuleSets), their settings; 11: raycontrol
  /// nodes (their import by invite with its PIN, ListNodes, DeleteNode, Refresh of a node, their profiles in Connect);
  /// 12: the profiles' tests (TestProfiles, Profile.test); 13: Ping, the setting icmp_through_node; 14: Trace, Ping's
  /// ttl; 15: the local forwards (the setting forwards); 16: TestConnection and ExitAddress; 17: the rules a node's
  /// subscription enforces (GetNodeRules, CheckNodeRules), the node's remote API for its admin (NodeAdminCall); 18: the
  /// settings connection_test_url, honest_connect and the tunnels' resolvers, Connection.honest_off; 19: the choice of
  /// a group's best profile (Group.auto_select, Connection.auto_select), the setting raycontrol_auto_switch; 20:
  /// the window's updates (CheckUpdate, FetchUpdate); 21: the check of a node's channel (CheckNode); 22: the profiles'
  /// traffic (Profile.up and down, ClearTraffic), the setting profile_traffic_statistics; 23: a profile's config as a
  /// file (ExportConfig); 24: chains and ShadowTLS (Profile.type), Group.front_proxy and landing_proxy;
  /// 25: the relay of a node's rule (NodeRule.relay_way, relay_country); 26: the user's devices on a node's LAN
  /// (Node.lan, ShowOnNodeLan), the setting lan_inbound_ports; 27: the user's own mesh node (the settings yggdrasil_…);
  /// 28: the direct link in a trusted network (GetHomeNetworks, TrustHomeNetwork, ForgetHomeNetwork), the setting
  /// lan_direct
  @$pb.TagNumber(4)
  $core.int get api => $_getIZ(3);
  @$pb.TagNumber(4)
  set api($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasApi() => $_has(3);
  @$pb.TagNumber(4)
  void clearApi() => $_clearField(4);

  /// what the core runs for the caller (1.69.2). Set by every daemon that knows it, whatever runs or does not: absent
  /// from an older daemon alone, which tells nothing of it (no number of api: the field's presence says it)
  @$pb.TagNumber(5)
  Connection get connection => $_getN(4);
  @$pb.TagNumber(5)
  set connection(Connection value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasConnection() => $_has(4);
  @$pb.TagNumber(5)
  void clearConnection() => $_clearField(5);
  @$pb.TagNumber(5)
  Connection ensureConnection() => $_ensure(4);

  /// the daemon runs without a service, with the rights of the user whose window started it (nikod private): no TUN,
  /// Connect in VPN mode is refused (FAILED_PRECONDITION), and the core stops with the window
  @$pb.TagNumber(6)
  $core.bool get private => $_getBF(5);
  @$pb.TagNumber(6)
  set private($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPrivate() => $_has(5);
  @$pb.TagNumber(6)
  void clearPrivate() => $_clearField(6);
}

/// What the core runs for the caller. The selected profile (GetSelected) is the one Connect takes by default, not
/// the one connected: a Connect that fails leaves the core as this says, and the selection where it was.
class Connection extends $pb.GeneratedMessage {
  factory Connection({
    $core.bool? running,
    $fixnum.Int64? profileId,
    $core.String? name,
    $core.String? mode,
    $core.String? honestOff,
    $core.bool? autoSelect,
    $fixnum.Int64? throughId,
  }) {
    final result = Connection._();
    if (running != null) result.running = running;
    if (profileId != null) result.profileId = profileId;
    if (name != null) result.name = name;
    if (mode != null) result.mode = mode;
    if (honestOff != null) result.honestOff = honestOff;
    if (autoSelect != null) result.autoSelect = autoSelect;
    if (throughId != null) result.throughId = throughId;
    return result;
  }

  Connection._();

  factory Connection.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Connection()..mergeFromBuffer(data, registry);
  factory Connection.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Connection()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Connection',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Connection.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'running')
    ..aInt64(2, _omitFieldNames ? '' : 'profileId')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'mode')
    ..aOS(5, _omitFieldNames ? '' : 'honestOff')
    ..aOB(6, _omitFieldNames ? '' : 'autoSelect')
    ..aInt64(7, _omitFieldNames ? '' : 'throughId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Connection clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Connection copyWith(void Function(Connection) updates) =>
      super.copyWith((message) => updates(message as Connection)) as Connection;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Connection() / Connection.new instead')
  static Connection create() => Connection._();
  static $pb.GeneratedMessage $_createMessage() => Connection._();
  @$core.override
  Connection createEmptyInstance() => Connection._();
  @$core.pragma('dart2js:noInline')
  static Connection getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Connection>(Connection.$_createMessage);
  static Connection? _defaultInstance;

  /// the core runs (StartedService's STARTED), whoever's it is
  @$pb.TagNumber(1)
  $core.bool get running => $_getBF(0);
  @$pb.TagNumber(1)
  set running($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRunning() => $_has(0);
  @$pb.TagNumber(1)
  void clearRunning() => $_clearField(1);

  /// the caller's profile whose config the core runs: the one the last Connect that succeeded started, also after
  /// the daemon started it again by itself. 0 where the core does not run, runs a config started without a profile
  /// (DesktopService.StartService), or is another user's
  @$pb.TagNumber(2)
  $fixnum.Int64 get profileId => $_getI64(1);
  @$pb.TagNumber(2)
  set profileId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasProfileId() => $_has(1);
  @$pb.TagNumber(2)
  void clearProfileId() => $_clearField(2);

  /// that profile's name when it was connected (the profile may be renamed or deleted since)
  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  /// proxy or vpn: the mode it was connected in, which the settings' service_mode may not be any more
  @$pb.TagNumber(4)
  $core.String get mode => $_getSZ(3);
  @$pb.TagNumber(4)
  set mode($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMode() => $_has(3);
  @$pb.TagNumber(4)
  void clearMode() => $_clearField(4);

  /// with honest_connect on in the config that runs: "" where it holds, else why not: NODE (the node has no niko-ack),
  /// STACK (the TUN's stack is not gVisor), PROXY_MODE (names in the rules, in proxy mode), FAKE_DNS_OFF, PRIVATE_DNS,
  /// CUSTOM_JSON (the user's JSON changes the DNS or the sniffing), PROTOCOL_RULE, SYSTEM_DNS (the node's rules by
  /// name beside the system's own DNS). Absent where it was off
  @$pb.TagNumber(5)
  $core.String get honestOff => $_getSZ(4);
  @$pb.TagNumber(5)
  set honestOff($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasHonestOff() => $_has(4);
  @$pb.TagNumber(5)
  void clearHonestOff() => $_clearField(5);

  /// the profile was connected with its group's choice (Group.auto_select): the core goes through whichever of the
  /// group's profiles answers soonest, now through_id (0: not known yet). Watch says CONNECTION when it moves
  @$pb.TagNumber(6)
  $core.bool get autoSelect => $_getBF(5);
  @$pb.TagNumber(6)
  set autoSelect($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAutoSelect() => $_has(5);
  @$pb.TagNumber(6)
  void clearAutoSelect() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get throughId => $_getI64(6);
  @$pb.TagNumber(7)
  set throughId($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasThroughId() => $_has(6);
  @$pb.TagNumber(7)
  void clearThroughId() => $_clearField(7);
}

class UpdateRequest extends $pb.GeneratedMessage {
  factory UpdateRequest({
    UpdateRequest_Kind? kind,
    $core.String? installed,
    $core.String? version,
    $core.bool? throughCore,
  }) {
    final result = UpdateRequest._();
    if (kind != null) result.kind = kind;
    if (installed != null) result.installed = installed;
    if (version != null) result.version = version;
    if (throughCore != null) result.throughCore = throughCore;
    return result;
  }

  UpdateRequest._();

  factory UpdateRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateRequest()..mergeFromBuffer(data, registry);
  factory UpdateRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: UpdateRequest.$_createMessage)
    ..aE<UpdateRequest_Kind>(1, _omitFieldNames ? '' : 'kind',
        enumValues: UpdateRequest_Kind.values)
    ..aOS(2, _omitFieldNames ? '' : 'installed')
    ..aOS(3, _omitFieldNames ? '' : 'version')
    ..aOB(4, _omitFieldNames ? '' : 'throughCore')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateRequest copyWith(void Function(UpdateRequest) updates) =>
      super.copyWith((message) => updates(message as UpdateRequest))
          as UpdateRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UpdateRequest() / UpdateRequest.new instead')
  static UpdateRequest create() => UpdateRequest._();
  static $pb.GeneratedMessage $_createMessage() => UpdateRequest._();
  @$core.override
  UpdateRequest createEmptyInstance() => UpdateRequest._();
  @$core.pragma('dart2js:noInline')
  static UpdateRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UpdateRequest>(
          UpdateRequest.$_createMessage);
  static UpdateRequest? _defaultInstance;

  @$pb.TagNumber(1)
  UpdateRequest_Kind get kind => $_getN(0);
  @$pb.TagNumber(1)
  set kind(UpdateRequest_Kind value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKind() => $_has(0);
  @$pb.TagNumber(1)
  void clearKind() => $_clearField(1);

  /// the window's version, X.Y.Z
  @$pb.TagNumber(2)
  $core.String get installed => $_getSZ(1);
  @$pb.TagNumber(2)
  set installed($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasInstalled() => $_has(1);
  @$pb.TagNumber(2)
  void clearInstalled() => $_clearField(2);

  /// FetchUpdate: the version CheckUpdate named
  @$pb.TagNumber(3)
  $core.String get version => $_getSZ(2);
  @$pb.TagNumber(3)
  set version($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasVersion() => $_has(2);
  @$pb.TagNumber(3)
  void clearVersion() => $_clearField(3);

  /// only through the caller's running core, never from this computer's own address: FAILED_PRECONDITION with none
  @$pb.TagNumber(4)
  $core.bool get throughCore => $_getBF(3);
  @$pb.TagNumber(4)
  set throughCore($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasThroughCore() => $_has(3);
  @$pb.TagNumber(4)
  void clearThroughCore() => $_clearField(4);
}

class Update extends $pb.GeneratedMessage {
  factory Update({
    $core.String? version,
    $core.String? notes,
    $core.String? page,
    $core.String? file,
    $fixnum.Int64? size,
  }) {
    final result = Update._();
    if (version != null) result.version = version;
    if (notes != null) result.notes = notes;
    if (page != null) result.page = page;
    if (file != null) result.file = file;
    if (size != null) result.size = size;
    return result;
  }

  Update._();

  factory Update.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Update()..mergeFromBuffer(data, registry);
  factory Update.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Update()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Update',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Update.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'version')
    ..aOS(2, _omitFieldNames ? '' : 'notes')
    ..aOS(3, _omitFieldNames ? '' : 'page')
    ..aOS(4, _omitFieldNames ? '' : 'file')
    ..aInt64(5, _omitFieldNames ? '' : 'size')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Update clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Update copyWith(void Function(Update) updates) =>
      super.copyWith((message) => updates(message as Update)) as Update;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Update() / Update.new instead')
  static Update create() => Update._();
  static $pb.GeneratedMessage $_createMessage() => Update._();
  @$core.override
  Update createEmptyInstance() => Update._();
  @$core.pragma('dart2js:noInline')
  static Update getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Update>(Update.$_createMessage);
  static Update? _defaultInstance;

  /// empty: none newer
  @$pb.TagNumber(1)
  $core.String get version => $_getSZ(0);
  @$pb.TagNumber(1)
  set version($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasVersion() => $_has(0);
  @$pb.TagNumber(1)
  void clearVersion() => $_clearField(1);

  /// GitHub's text of the release (Markdown), which no signature covers, and its page there
  @$pb.TagNumber(2)
  $core.String get notes => $_getSZ(1);
  @$pb.TagNumber(2)
  set notes($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNotes() => $_has(1);
  @$pb.TagNumber(2)
  void clearNotes() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get page => $_getSZ(2);
  @$pb.TagNumber(3)
  set page($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPage() => $_has(2);
  @$pb.TagNumber(3)
  void clearPage() => $_clearField(3);

  /// the file for this copy and its size
  @$pb.TagNumber(4)
  $core.String get file => $_getSZ(3);
  @$pb.TagNumber(4)
  set file($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFile() => $_has(3);
  @$pb.TagNumber(4)
  void clearFile() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get size => $_getI64(4);
  @$pb.TagNumber(5)
  set size($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSize() => $_has(4);
  @$pb.TagNumber(5)
  void clearSize() => $_clearField(5);
}

class UpdateChunk extends $pb.GeneratedMessage {
  factory UpdateChunk({
    $fixnum.Int64? done,
    $fixnum.Int64? size,
    $core.List<$core.int>? data,
  }) {
    final result = UpdateChunk._();
    if (done != null) result.done = done;
    if (size != null) result.size = size;
    if (data != null) result.data = data;
    return result;
  }

  UpdateChunk._();

  factory UpdateChunk.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateChunk()..mergeFromBuffer(data, registry);
  factory UpdateChunk.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      UpdateChunk()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UpdateChunk',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: UpdateChunk.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'done')
    ..aInt64(2, _omitFieldNames ? '' : 'size')
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'data', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateChunk clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UpdateChunk copyWith(void Function(UpdateChunk) updates) =>
      super.copyWith((message) => updates(message as UpdateChunk))
          as UpdateChunk;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use UpdateChunk() / UpdateChunk.new instead')
  static UpdateChunk create() => UpdateChunk._();
  static $pb.GeneratedMessage $_createMessage() => UpdateChunk._();
  @$core.override
  UpdateChunk createEmptyInstance() => UpdateChunk._();
  @$core.pragma('dart2js:noInline')
  static UpdateChunk getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UpdateChunk>(
          UpdateChunk.$_createMessage);
  static UpdateChunk? _defaultInstance;

  /// while it is downloaded: the bytes that have come
  @$pb.TagNumber(1)
  $fixnum.Int64 get done => $_getI64(0);
  @$pb.TagNumber(1)
  set done($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDone() => $_has(0);
  @$pb.TagNumber(1)
  void clearDone() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get size => $_getI64(1);
  @$pb.TagNumber(2)
  set size($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSize() => $_has(1);
  @$pb.TagNumber(2)
  void clearSize() => $_clearField(2);

  /// once it is checked: the file's next bytes
  @$pb.TagNumber(3)
  $core.List<$core.int> get data => $_getN(2);
  @$pb.TagNumber(3)
  set data($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasData() => $_has(2);
  @$pb.TagNumber(3)
  void clearData() => $_clearField(3);
}

class PingRequest extends $pb.GeneratedMessage {
  factory PingRequest({
    $core.String? host,
    $core.int? count,
    $core.int? intervalMs,
    $core.int? size,
    $core.int? timeoutMs,
    $core.int? ttl,
  }) {
    final result = PingRequest._();
    if (host != null) result.host = host;
    if (count != null) result.count = count;
    if (intervalMs != null) result.intervalMs = intervalMs;
    if (size != null) result.size = size;
    if (timeoutMs != null) result.timeoutMs = timeoutMs;
    if (ttl != null) result.ttl = ttl;
    return result;
  }

  PingRequest._();

  factory PingRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingRequest()..mergeFromBuffer(data, registry);
  factory PingRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PingRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: PingRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'host')
    ..aI(2, _omitFieldNames ? '' : 'count', fieldType: $pb.PbFieldType.OU3)
    ..aI(3, _omitFieldNames ? '' : 'intervalMs', fieldType: $pb.PbFieldType.OU3)
    ..aI(4, _omitFieldNames ? '' : 'size', fieldType: $pb.PbFieldType.OU3)
    ..aI(5, _omitFieldNames ? '' : 'timeoutMs', fieldType: $pb.PbFieldType.OU3)
    ..aI(6, _omitFieldNames ? '' : 'ttl', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingRequest copyWith(void Function(PingRequest) updates) =>
      super.copyWith((message) => updates(message as PingRequest))
          as PingRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PingRequest() / PingRequest.new instead')
  static PingRequest create() => PingRequest._();
  static $pb.GeneratedMessage $_createMessage() => PingRequest._();
  @$core.override
  PingRequest createEmptyInstance() => PingRequest._();
  @$core.pragma('dart2js:noInline')
  static PingRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PingRequest>(
          PingRequest.$_createMessage);
  static PingRequest? _defaultInstance;

  /// an address, or a name the core's DNS resolves
  @$pb.TagNumber(1)
  $core.String get host => $_getSZ(0);
  @$pb.TagNumber(1)
  set host($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHost() => $_has(0);
  @$pb.TagNumber(1)
  void clearHost() => $_clearField(1);

  /// how many echo requests: 4 where 0, 1000 at most
  @$pb.TagNumber(2)
  $core.int get count => $_getIZ(1);
  @$pb.TagNumber(2)
  set count($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCount() => $_has(1);
  @$pb.TagNumber(2)
  void clearCount() => $_clearField(2);

  /// between two requests, in milliseconds: 1000 where 0, from 100 (a raycontrol node takes 30 echoes a second of a
  /// user) to 60000
  @$pb.TagNumber(3)
  $core.int get intervalMs => $_getIZ(2);
  @$pb.TagNumber(3)
  set intervalMs($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIntervalMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearIntervalMs() => $_clearField(3);

  /// the echo's data, in bytes: 56 where not given, 65000 at most. The requests say "don't fragment": a naive node
  /// carries 1452 at most and answers a longer echo with too big at 1480 (IPv4) or 1500 (IPv6)
  @$pb.TagNumber(4)
  $core.int get size => $_getIZ(3);
  @$pb.TagNumber(4)
  set size($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSize() => $_has(3);
  @$pb.TagNumber(4)
  void clearSize() => $_clearField(4);

  /// how long an answer is waited for, in milliseconds: 5000 where 0, from 100 to 60000. A naive node forgets an echo
  /// after 5 s: a later answer never comes
  @$pb.TagNumber(5)
  $core.int get timeoutMs => $_getIZ(4);
  @$pb.TagNumber(5)
  set timeoutMs($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTimeoutMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearTimeoutMs() => $_clearField(5);

  /// the requests' IP TTL or hop limit: 64 where 0, 255 at most. A router where it ends answers "time exceeded". A
  /// naive node sends with 1 to 64 (icmp-v1 §3): more is refused there, as the node would send with 64
  @$pb.TagNumber(6)
  $core.int get ttl => $_getIZ(5);
  @$pb.TagNumber(6)
  set ttl($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTtl() => $_has(5);
  @$pb.TagNumber(6)
  void clearTtl() => $_clearField(6);
}

/// One of start, probe and summary.
class PingReply extends $pb.GeneratedMessage {
  factory PingReply({
    PingStart? start,
    PingProbe? probe,
    PingSummary? summary,
  }) {
    final result = PingReply._();
    if (start != null) result.start = start;
    if (probe != null) result.probe = probe;
    if (summary != null) result.summary = summary;
    return result;
  }

  PingReply._();

  factory PingReply.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingReply()..mergeFromBuffer(data, registry);
  factory PingReply.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingReply()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PingReply',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: PingReply.$_createMessage)
    ..aOM<PingStart>(1, _omitFieldNames ? '' : 'start',
        subBuilder: PingStart.$_createMessage)
    ..aOM<PingProbe>(2, _omitFieldNames ? '' : 'probe',
        subBuilder: PingProbe.$_createMessage)
    ..aOM<PingSummary>(3, _omitFieldNames ? '' : 'summary',
        subBuilder: PingSummary.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingReply clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingReply copyWith(void Function(PingReply) updates) =>
      super.copyWith((message) => updates(message as PingReply)) as PingReply;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PingReply() / PingReply.new instead')
  static PingReply create() => PingReply._();
  static $pb.GeneratedMessage $_createMessage() => PingReply._();
  @$core.override
  PingReply createEmptyInstance() => PingReply._();
  @$core.pragma('dart2js:noInline')
  static PingReply getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PingReply>(PingReply.$_createMessage);
  static PingReply? _defaultInstance;

  @$pb.TagNumber(1)
  PingStart get start => $_getN(0);
  @$pb.TagNumber(1)
  set start(PingStart value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStart() => $_has(0);
  @$pb.TagNumber(1)
  void clearStart() => $_clearField(1);
  @$pb.TagNumber(1)
  PingStart ensureStart() => $_ensure(0);

  @$pb.TagNumber(2)
  PingProbe get probe => $_getN(1);
  @$pb.TagNumber(2)
  set probe(PingProbe value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasProbe() => $_has(1);
  @$pb.TagNumber(2)
  void clearProbe() => $_clearField(2);
  @$pb.TagNumber(2)
  PingProbe ensureProbe() => $_ensure(1);

  @$pb.TagNumber(3)
  PingSummary get summary => $_getN(2);
  @$pb.TagNumber(3)
  set summary(PingSummary value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasSummary() => $_has(2);
  @$pb.TagNumber(3)
  void clearSummary() => $_clearField(3);
  @$pb.TagNumber(3)
  PingSummary ensureSummary() => $_ensure(2);
}

/// What is pinged, before the first probe.
class PingStart extends $pb.GeneratedMessage {
  factory PingStart({
    $core.String? address,
    $core.String? outbound,
    $core.String? outboundType,
    $core.int? size,
    $core.int? ttl,
  }) {
    final result = PingStart._();
    if (address != null) result.address = address;
    if (outbound != null) result.outbound = outbound;
    if (outboundType != null) result.outboundType = outboundType;
    if (size != null) result.size = size;
    if (ttl != null) result.ttl = ttl;
    return result;
  }

  PingStart._();

  factory PingStart.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingStart()..mergeFromBuffer(data, registry);
  factory PingStart.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingStart()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PingStart',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: PingStart.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'address')
    ..aOS(2, _omitFieldNames ? '' : 'outbound')
    ..aOS(3, _omitFieldNames ? '' : 'outboundType')
    ..aI(4, _omitFieldNames ? '' : 'size', fieldType: $pb.PbFieldType.OU3)
    ..aI(5, _omitFieldNames ? '' : 'ttl', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingStart clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingStart copyWith(void Function(PingStart) updates) =>
      super.copyWith((message) => updates(message as PingStart)) as PingStart;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PingStart() / PingStart.new instead')
  static PingStart create() => PingStart._();
  static $pb.GeneratedMessage $_createMessage() => PingStart._();
  @$core.override
  PingStart createEmptyInstance() => PingStart._();
  @$core.pragma('dart2js:noInline')
  static PingStart getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PingStart>(PingStart.$_createMessage);
  static PingStart? _defaultInstance;

  /// the address the requests go to: the host, or what the core's DNS answered for it
  @$pb.TagNumber(1)
  $core.String get address => $_getSZ(0);
  @$pb.TagNumber(1)
  set address($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAddress() => $_has(0);
  @$pb.TagNumber(1)
  void clearAddress() => $_clearField(1);

  /// the outbound whose port takes them: its tag and type
  @$pb.TagNumber(2)
  $core.String get outbound => $_getSZ(1);
  @$pb.TagNumber(2)
  set outbound($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOutbound() => $_has(1);
  @$pb.TagNumber(2)
  void clearOutbound() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get outboundType => $_getSZ(2);
  @$pb.TagNumber(3)
  set outboundType($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOutboundType() => $_has(2);
  @$pb.TagNumber(3)
  void clearOutboundType() => $_clearField(3);

  /// the echo's data, in bytes
  @$pb.TagNumber(4)
  $core.int get size => $_getIZ(3);
  @$pb.TagNumber(4)
  set size($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSize() => $_has(3);
  @$pb.TagNumber(4)
  void clearSize() => $_clearField(4);

  /// the requests' IP TTL or hop limit
  @$pb.TagNumber(5)
  $core.int get ttl => $_getIZ(4);
  @$pb.TagNumber(5)
  set ttl($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTtl() => $_has(4);
  @$pb.TagNumber(5)
  void clearTtl() => $_clearField(5);
}

class PingProbe extends $pb.GeneratedMessage {
  factory PingProbe({
    $core.int? seq,
    PingProbe_Outcome? outcome,
    $core.String? from,
    $fixnum.Int64? rttUs,
    $core.int? bytes,
    $core.int? code,
    $core.int? mtu,
  }) {
    final result = PingProbe._();
    if (seq != null) result.seq = seq;
    if (outcome != null) result.outcome = outcome;
    if (from != null) result.from = from;
    if (rttUs != null) result.rttUs = rttUs;
    if (bytes != null) result.bytes = bytes;
    if (code != null) result.code = code;
    if (mtu != null) result.mtu = mtu;
    return result;
  }

  PingProbe._();

  factory PingProbe.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingProbe()..mergeFromBuffer(data, registry);
  factory PingProbe.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingProbe()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PingProbe',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: PingProbe.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'seq', fieldType: $pb.PbFieldType.OU3)
    ..aE<PingProbe_Outcome>(2, _omitFieldNames ? '' : 'outcome',
        enumValues: PingProbe_Outcome.values)
    ..aOS(3, _omitFieldNames ? '' : 'from')
    ..aInt64(4, _omitFieldNames ? '' : 'rttUs')
    ..aI(5, _omitFieldNames ? '' : 'bytes', fieldType: $pb.PbFieldType.OU3)
    ..aI(6, _omitFieldNames ? '' : 'code', fieldType: $pb.PbFieldType.OU3)
    ..aI(7, _omitFieldNames ? '' : 'mtu', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingProbe clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingProbe copyWith(void Function(PingProbe) updates) =>
      super.copyWith((message) => updates(message as PingProbe)) as PingProbe;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PingProbe() / PingProbe.new instead')
  static PingProbe create() => PingProbe._();
  static $pb.GeneratedMessage $_createMessage() => PingProbe._();
  @$core.override
  PingProbe createEmptyInstance() => PingProbe._();
  @$core.pragma('dart2js:noInline')
  static PingProbe getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PingProbe>(PingProbe.$_createMessage);
  static PingProbe? _defaultInstance;

  /// from 1
  @$pb.TagNumber(1)
  $core.int get seq => $_getIZ(0);
  @$pb.TagNumber(1)
  set seq($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSeq() => $_has(0);
  @$pb.TagNumber(1)
  void clearSeq() => $_clearField(1);

  @$pb.TagNumber(2)
  PingProbe_Outcome get outcome => $_getN(1);
  @$pb.TagNumber(2)
  set outcome(PingProbe_Outcome value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasOutcome() => $_has(1);
  @$pb.TagNumber(2)
  void clearOutcome() => $_clearField(2);

  /// who answered: the destination, or the router that sent the error
  @$pb.TagNumber(3)
  $core.String get from => $_getSZ(2);
  @$pb.TagNumber(3)
  set from($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasFrom() => $_has(2);
  @$pb.TagNumber(3)
  void clearFrom() => $_clearField(3);

  /// from the request handed to the port to its answer, in microseconds
  @$pb.TagNumber(4)
  $fixnum.Int64 get rttUs => $_getI64(3);
  @$pb.TagNumber(4)
  set rttUs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRttUs() => $_has(3);
  @$pb.TagNumber(4)
  void clearRttUs() => $_clearField(4);

  /// a reply's ICMP message, in bytes: its data and the 8 of its header
  @$pb.TagNumber(5)
  $core.int get bytes => $_getIZ(4);
  @$pb.TagNumber(5)
  set bytes($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasBytes() => $_has(4);
  @$pb.TagNumber(5)
  void clearBytes() => $_clearField(5);

  /// an error's ICMP code
  @$pb.TagNumber(6)
  $core.int get code => $_getIZ(5);
  @$pb.TagNumber(6)
  set code($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCode() => $_has(5);
  @$pb.TagNumber(6)
  void clearCode() => $_clearField(6);

  /// TOO_BIG: the largest IP packet that passes, 0 where the router said none
  @$pb.TagNumber(7)
  $core.int get mtu => $_getIZ(6);
  @$pb.TagNumber(7)
  set mtu($core.int value) => $_setUnsignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMtu() => $_has(6);
  @$pb.TagNumber(7)
  void clearMtu() => $_clearField(7);
}

class PingSummary extends $pb.GeneratedMessage {
  factory PingSummary({
    $core.int? sent,
    $core.int? received,
    $core.int? errors,
    $fixnum.Int64? rttMinUs,
    $fixnum.Int64? rttAvgUs,
    $fixnum.Int64? rttMaxUs,
    $fixnum.Int64? rttMdevUs,
  }) {
    final result = PingSummary._();
    if (sent != null) result.sent = sent;
    if (received != null) result.received = received;
    if (errors != null) result.errors = errors;
    if (rttMinUs != null) result.rttMinUs = rttMinUs;
    if (rttAvgUs != null) result.rttAvgUs = rttAvgUs;
    if (rttMaxUs != null) result.rttMaxUs = rttMaxUs;
    if (rttMdevUs != null) result.rttMdevUs = rttMdevUs;
    return result;
  }

  PingSummary._();

  factory PingSummary.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingSummary()..mergeFromBuffer(data, registry);
  factory PingSummary.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PingSummary()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PingSummary',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: PingSummary.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'sent', fieldType: $pb.PbFieldType.OU3)
    ..aI(2, _omitFieldNames ? '' : 'received', fieldType: $pb.PbFieldType.OU3)
    ..aI(3, _omitFieldNames ? '' : 'errors', fieldType: $pb.PbFieldType.OU3)
    ..aInt64(4, _omitFieldNames ? '' : 'rttMinUs')
    ..aInt64(5, _omitFieldNames ? '' : 'rttAvgUs')
    ..aInt64(6, _omitFieldNames ? '' : 'rttMaxUs')
    ..aInt64(7, _omitFieldNames ? '' : 'rttMdevUs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingSummary clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PingSummary copyWith(void Function(PingSummary) updates) =>
      super.copyWith((message) => updates(message as PingSummary))
          as PingSummary;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PingSummary() / PingSummary.new instead')
  static PingSummary create() => PingSummary._();
  static $pb.GeneratedMessage $_createMessage() => PingSummary._();
  @$core.override
  PingSummary createEmptyInstance() => PingSummary._();
  @$core.pragma('dart2js:noInline')
  static PingSummary getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PingSummary>(
          PingSummary.$_createMessage);
  static PingSummary? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get sent => $_getIZ(0);
  @$pb.TagNumber(1)
  set sent($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSent() => $_has(0);
  @$pb.TagNumber(1)
  void clearSent() => $_clearField(1);

  /// echo replies
  @$pb.TagNumber(2)
  $core.int get received => $_getIZ(1);
  @$pb.TagNumber(2)
  set received($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReceived() => $_has(1);
  @$pb.TagNumber(2)
  void clearReceived() => $_clearField(2);

  /// the probes answered with an error (UNREACHABLE, TIME_EXCEEDED, TOO_BIG): lost too
  @$pb.TagNumber(3)
  $core.int get errors => $_getIZ(2);
  @$pb.TagNumber(3)
  set errors($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasErrors() => $_has(2);
  @$pb.TagNumber(3)
  void clearErrors() => $_clearField(3);

  /// the replies' round trips, in microseconds: 0 where none came
  @$pb.TagNumber(4)
  $fixnum.Int64 get rttMinUs => $_getI64(3);
  @$pb.TagNumber(4)
  set rttMinUs($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRttMinUs() => $_has(3);
  @$pb.TagNumber(4)
  void clearRttMinUs() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get rttAvgUs => $_getI64(4);
  @$pb.TagNumber(5)
  set rttAvgUs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRttAvgUs() => $_has(4);
  @$pb.TagNumber(5)
  void clearRttAvgUs() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get rttMaxUs => $_getI64(5);
  @$pb.TagNumber(6)
  set rttMaxUs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRttMaxUs() => $_has(5);
  @$pb.TagNumber(6)
  void clearRttMaxUs() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get rttMdevUs => $_getI64(6);
  @$pb.TagNumber(7)
  set rttMdevUs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRttMdevUs() => $_has(6);
  @$pb.TagNumber(7)
  void clearRttMdevUs() => $_clearField(7);
}

class TraceRequest extends $pb.GeneratedMessage {
  factory TraceRequest({
    $core.String? host,
    $core.int? maxHops,
    $core.int? cycles,
    $core.int? intervalMs,
    $core.int? size,
    $core.int? timeoutMs,
    $core.int? rate,
  }) {
    final result = TraceRequest._();
    if (host != null) result.host = host;
    if (maxHops != null) result.maxHops = maxHops;
    if (cycles != null) result.cycles = cycles;
    if (intervalMs != null) result.intervalMs = intervalMs;
    if (size != null) result.size = size;
    if (timeoutMs != null) result.timeoutMs = timeoutMs;
    if (rate != null) result.rate = rate;
    return result;
  }

  TraceRequest._();

  factory TraceRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceRequest()..mergeFromBuffer(data, registry);
  factory TraceRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TraceRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: TraceRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'host')
    ..aI(2, _omitFieldNames ? '' : 'maxHops', fieldType: $pb.PbFieldType.OU3)
    ..aI(3, _omitFieldNames ? '' : 'cycles', fieldType: $pb.PbFieldType.OU3)
    ..aI(4, _omitFieldNames ? '' : 'intervalMs', fieldType: $pb.PbFieldType.OU3)
    ..aI(5, _omitFieldNames ? '' : 'size', fieldType: $pb.PbFieldType.OU3)
    ..aI(6, _omitFieldNames ? '' : 'timeoutMs', fieldType: $pb.PbFieldType.OU3)
    ..aI(7, _omitFieldNames ? '' : 'rate', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceRequest copyWith(void Function(TraceRequest) updates) =>
      super.copyWith((message) => updates(message as TraceRequest))
          as TraceRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TraceRequest() / TraceRequest.new instead')
  static TraceRequest create() => TraceRequest._();
  static $pb.GeneratedMessage $_createMessage() => TraceRequest._();
  @$core.override
  TraceRequest createEmptyInstance() => TraceRequest._();
  @$core.pragma('dart2js:noInline')
  static TraceRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TraceRequest>(
          TraceRequest.$_createMessage);
  static TraceRequest? _defaultInstance;

  /// an address, or a name the core's DNS resolves
  @$pb.TagNumber(1)
  $core.String get host => $_getSZ(0);
  @$pb.TagNumber(1)
  set host($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHost() => $_has(0);
  @$pb.TagNumber(1)
  void clearHost() => $_clearField(1);

  /// the last hop probed: 30 where 0. Through a naive node 64 at most (it sends with a hop limit of 1 to 64), else
  /// 254
  @$pb.TagNumber(2)
  $core.int get maxHops => $_getIZ(1);
  @$pb.TagNumber(2)
  set maxHops($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMaxHops() => $_has(1);
  @$pb.TagNumber(2)
  void clearMaxHops() => $_clearField(2);

  /// the rounds, a probe for each hop in each: 10 where 0, 100 at most; max_hops × cycles is 3000 at most
  @$pb.TagNumber(3)
  $core.int get cycles => $_getIZ(2);
  @$pb.TagNumber(3)
  set cycles($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCycles() => $_has(2);
  @$pb.TagNumber(3)
  void clearCycles() => $_clearField(3);

  /// between the starts of two rounds, in milliseconds: 1000 where 0, from 100 to 60000. A round that takes longer to
  /// send (its hops at the rate) is followed by the next at once
  @$pb.TagNumber(4)
  $core.int get intervalMs => $_getIZ(3);
  @$pb.TagNumber(4)
  set intervalMs($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasIntervalMs() => $_has(3);
  @$pb.TagNumber(4)
  void clearIntervalMs() => $_clearField(4);

  /// the echo's data, in bytes: 56 where not given; Ping's bounds, and 1452 at most through a naive node (it answers a
  /// longer echo "too big" itself, and the way is not probed)
  @$pb.TagNumber(5)
  $core.int get size => $_getIZ(4);
  @$pb.TagNumber(5)
  set size($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSize() => $_has(4);
  @$pb.TagNumber(5)
  void clearSize() => $_clearField(5);

  /// how long an answer is waited for, in milliseconds: 5000 where 0, from 100 to 5000 (a naive node forgets an echo
  /// after 5 s)
  @$pb.TagNumber(6)
  $core.int get timeoutMs => $_getIZ(5);
  @$pb.TagNumber(6)
  set timeoutMs($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTimeoutMs() => $_has(5);
  @$pb.TagNumber(6)
  void clearTimeoutMs() => $_clearField(6);

  /// the probes a second: 10 where 0, 20 at most. Faster reads as loss: the node drops what is over its limits
  @$pb.TagNumber(7)
  $core.int get rate => $_getIZ(6);
  @$pb.TagNumber(7)
  set rate($core.int value) => $_setUnsignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRate() => $_has(6);
  @$pb.TagNumber(7)
  void clearRate() => $_clearField(7);
}

/// One of start, probe and summary.
class TraceReply extends $pb.GeneratedMessage {
  factory TraceReply({
    TraceStart? start,
    TraceProbe? probe,
    TraceSummary? summary,
  }) {
    final result = TraceReply._();
    if (start != null) result.start = start;
    if (probe != null) result.probe = probe;
    if (summary != null) result.summary = summary;
    return result;
  }

  TraceReply._();

  factory TraceReply.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceReply()..mergeFromBuffer(data, registry);
  factory TraceReply.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceReply()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TraceReply',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: TraceReply.$_createMessage)
    ..aOM<TraceStart>(1, _omitFieldNames ? '' : 'start',
        subBuilder: TraceStart.$_createMessage)
    ..aOM<TraceProbe>(2, _omitFieldNames ? '' : 'probe',
        subBuilder: TraceProbe.$_createMessage)
    ..aOM<TraceSummary>(3, _omitFieldNames ? '' : 'summary',
        subBuilder: TraceSummary.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceReply clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceReply copyWith(void Function(TraceReply) updates) =>
      super.copyWith((message) => updates(message as TraceReply)) as TraceReply;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TraceReply() / TraceReply.new instead')
  static TraceReply create() => TraceReply._();
  static $pb.GeneratedMessage $_createMessage() => TraceReply._();
  @$core.override
  TraceReply createEmptyInstance() => TraceReply._();
  @$core.pragma('dart2js:noInline')
  static TraceReply getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TraceReply>(TraceReply.$_createMessage);
  static TraceReply? _defaultInstance;

  @$pb.TagNumber(1)
  TraceStart get start => $_getN(0);
  @$pb.TagNumber(1)
  set start(TraceStart value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStart() => $_has(0);
  @$pb.TagNumber(1)
  void clearStart() => $_clearField(1);
  @$pb.TagNumber(1)
  TraceStart ensureStart() => $_ensure(0);

  @$pb.TagNumber(2)
  TraceProbe get probe => $_getN(1);
  @$pb.TagNumber(2)
  set probe(TraceProbe value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasProbe() => $_has(1);
  @$pb.TagNumber(2)
  void clearProbe() => $_clearField(2);
  @$pb.TagNumber(2)
  TraceProbe ensureProbe() => $_ensure(1);

  @$pb.TagNumber(3)
  TraceSummary get summary => $_getN(2);
  @$pb.TagNumber(3)
  set summary(TraceSummary value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasSummary() => $_has(2);
  @$pb.TagNumber(3)
  void clearSummary() => $_clearField(3);
  @$pb.TagNumber(3)
  TraceSummary ensureSummary() => $_ensure(2);
}

/// What is traced, before the first probe.
class TraceStart extends $pb.GeneratedMessage {
  factory TraceStart({
    $core.String? address,
    $core.String? outbound,
    $core.String? outboundType,
    $core.int? size,
    $core.int? maxHops,
    $core.int? cycles,
    TraceStart_Node? node,
  }) {
    final result = TraceStart._();
    if (address != null) result.address = address;
    if (outbound != null) result.outbound = outbound;
    if (outboundType != null) result.outboundType = outboundType;
    if (size != null) result.size = size;
    if (maxHops != null) result.maxHops = maxHops;
    if (cycles != null) result.cycles = cycles;
    if (node != null) result.node = node;
    return result;
  }

  TraceStart._();

  factory TraceStart.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceStart()..mergeFromBuffer(data, registry);
  factory TraceStart.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceStart()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TraceStart',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: TraceStart.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'address')
    ..aOS(2, _omitFieldNames ? '' : 'outbound')
    ..aOS(3, _omitFieldNames ? '' : 'outboundType')
    ..aI(4, _omitFieldNames ? '' : 'size', fieldType: $pb.PbFieldType.OU3)
    ..aI(5, _omitFieldNames ? '' : 'maxHops', fieldType: $pb.PbFieldType.OU3)
    ..aI(6, _omitFieldNames ? '' : 'cycles', fieldType: $pb.PbFieldType.OU3)
    ..aE<TraceStart_Node>(7, _omitFieldNames ? '' : 'node',
        enumValues: TraceStart_Node.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceStart clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceStart copyWith(void Function(TraceStart) updates) =>
      super.copyWith((message) => updates(message as TraceStart)) as TraceStart;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TraceStart() / TraceStart.new instead')
  static TraceStart create() => TraceStart._();
  static $pb.GeneratedMessage $_createMessage() => TraceStart._();
  @$core.override
  TraceStart createEmptyInstance() => TraceStart._();
  @$core.pragma('dart2js:noInline')
  static TraceStart getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TraceStart>(TraceStart.$_createMessage);
  static TraceStart? _defaultInstance;

  /// the address the probes go to: the host, or what the core's DNS answered for it
  @$pb.TagNumber(1)
  $core.String get address => $_getSZ(0);
  @$pb.TagNumber(1)
  set address($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAddress() => $_has(0);
  @$pb.TagNumber(1)
  void clearAddress() => $_clearField(1);

  /// the outbound whose port takes them: its tag and type
  @$pb.TagNumber(2)
  $core.String get outbound => $_getSZ(1);
  @$pb.TagNumber(2)
  set outbound($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOutbound() => $_has(1);
  @$pb.TagNumber(2)
  void clearOutbound() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get outboundType => $_getSZ(2);
  @$pb.TagNumber(3)
  set outboundType($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOutboundType() => $_has(2);
  @$pb.TagNumber(3)
  void clearOutboundType() => $_clearField(3);

  /// the echo's data, in bytes
  @$pb.TagNumber(4)
  $core.int get size => $_getIZ(3);
  @$pb.TagNumber(4)
  set size($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSize() => $_has(3);
  @$pb.TagNumber(4)
  void clearSize() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get maxHops => $_getIZ(4);
  @$pb.TagNumber(5)
  set maxHops($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMaxHops() => $_has(4);
  @$pb.TagNumber(5)
  void clearMaxHops() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get cycles => $_getIZ(5);
  @$pb.TagNumber(6)
  set cycles($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCycles() => $_has(5);
  @$pb.TagNumber(6)
  void clearCycles() => $_clearField(6);

  @$pb.TagNumber(7)
  TraceStart_Node get node => $_getN(6);
  @$pb.TagNumber(7)
  set node(TraceStart_Node value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasNode() => $_has(6);
  @$pb.TagNumber(7)
  void clearNode() => $_clearField(7);
}

/// A probe's outcome, as it is known. Those sent past the hop that ends the way are not said, but for what the
/// router that ends the way said to them: a router says "host unreachable" seconds late and to the probes it still
/// held, whatever their hop limits, and the summary shows that at the router's hop.
class TraceProbe extends $pb.GeneratedMessage {
  factory TraceProbe({
    $core.int? hop,
    $core.int? cycle,
    PingProbe_Outcome? outcome,
    $core.String? from,
    $fixnum.Int64? rttUs,
    $core.int? code,
    $core.int? mtu,
  }) {
    final result = TraceProbe._();
    if (hop != null) result.hop = hop;
    if (cycle != null) result.cycle = cycle;
    if (outcome != null) result.outcome = outcome;
    if (from != null) result.from = from;
    if (rttUs != null) result.rttUs = rttUs;
    if (code != null) result.code = code;
    if (mtu != null) result.mtu = mtu;
    return result;
  }

  TraceProbe._();

  factory TraceProbe.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceProbe()..mergeFromBuffer(data, registry);
  factory TraceProbe.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceProbe()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TraceProbe',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: TraceProbe.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'hop', fieldType: $pb.PbFieldType.OU3)
    ..aI(2, _omitFieldNames ? '' : 'cycle', fieldType: $pb.PbFieldType.OU3)
    ..aE<PingProbe_Outcome>(3, _omitFieldNames ? '' : 'outcome',
        enumValues: PingProbe_Outcome.values)
    ..aOS(4, _omitFieldNames ? '' : 'from')
    ..aInt64(5, _omitFieldNames ? '' : 'rttUs')
    ..aI(6, _omitFieldNames ? '' : 'code', fieldType: $pb.PbFieldType.OU3)
    ..aI(7, _omitFieldNames ? '' : 'mtu', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceProbe clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceProbe copyWith(void Function(TraceProbe) updates) =>
      super.copyWith((message) => updates(message as TraceProbe)) as TraceProbe;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TraceProbe() / TraceProbe.new instead')
  static TraceProbe create() => TraceProbe._();
  static $pb.GeneratedMessage $_createMessage() => TraceProbe._();
  @$core.override
  TraceProbe createEmptyInstance() => TraceProbe._();
  @$core.pragma('dart2js:noInline')
  static TraceProbe getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TraceProbe>(TraceProbe.$_createMessage);
  static TraceProbe? _defaultInstance;

  /// 0: the node (TraceStart.node); from 1: the routers after it
  @$pb.TagNumber(1)
  $core.int get hop => $_getIZ(0);
  @$pb.TagNumber(1)
  set hop($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHop() => $_has(0);
  @$pb.TagNumber(1)
  void clearHop() => $_clearField(1);

  /// the round, from 1
  @$pb.TagNumber(2)
  $core.int get cycle => $_getIZ(1);
  @$pb.TagNumber(2)
  set cycle($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCycle() => $_has(1);
  @$pb.TagNumber(2)
  void clearCycle() => $_clearField(2);

  /// REPLY: the destination's, the way ends at this hop; TIME_EXCEEDED: the hop's router; UNREACHABLE and TOO_BIG:
  /// the way ends at this router; TIMEOUT: no answer. Hop 0 of a node that sends the echoes itself is its refusal
  /// of the echo to loopback, as it came: UNREACHABLE from 127.0.0.1 or ::1 with the code of "prohibited" (13, in
  /// IPv6 1)
  @$pb.TagNumber(3)
  PingProbe_Outcome get outcome => $_getN(2);
  @$pb.TagNumber(3)
  set outcome(PingProbe_Outcome value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasOutcome() => $_has(2);
  @$pb.TagNumber(3)
  void clearOutcome() => $_clearField(3);

  /// who answered
  @$pb.TagNumber(4)
  $core.String get from => $_getSZ(3);
  @$pb.TagNumber(4)
  set from($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFrom() => $_has(3);
  @$pb.TagNumber(4)
  void clearFrom() => $_clearField(4);

  /// from the request handed to the port to its answer, in microseconds
  @$pb.TagNumber(5)
  $fixnum.Int64 get rttUs => $_getI64(4);
  @$pb.TagNumber(5)
  set rttUs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRttUs() => $_has(4);
  @$pb.TagNumber(5)
  void clearRttUs() => $_clearField(5);

  /// an error's ICMP code
  @$pb.TagNumber(6)
  $core.int get code => $_getIZ(5);
  @$pb.TagNumber(6)
  set code($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasCode() => $_has(5);
  @$pb.TagNumber(6)
  void clearCode() => $_clearField(6);

  /// TOO_BIG: the largest IP packet that passes, 0 where the router said none
  @$pb.TagNumber(7)
  $core.int get mtu => $_getIZ(6);
  @$pb.TagNumber(7)
  set mtu($core.int value) => $_setUnsignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMtu() => $_has(6);
  @$pb.TagNumber(7)
  void clearMtu() => $_clearField(7);
}

class TraceSummary extends $pb.GeneratedMessage {
  factory TraceSummary({
    $core.Iterable<TraceHop>? hops,
    TraceSummary_End? end,
    $core.int? sent,
    $core.bool? firstLimitReached,
  }) {
    final result = TraceSummary._();
    if (hops != null) result.hops.addAll(hops);
    if (end != null) result.end = end;
    if (sent != null) result.sent = sent;
    if (firstLimitReached != null) result.firstLimitReached = firstLimitReached;
    return result;
  }

  TraceSummary._();

  factory TraceSummary.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceSummary()..mergeFromBuffer(data, registry);
  factory TraceSummary.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceSummary()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TraceSummary',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: TraceSummary.$_createMessage)
    ..pPM<TraceHop>(1, _omitFieldNames ? '' : 'hops',
        subBuilder: TraceHop.$_createMessage)
    ..aE<TraceSummary_End>(2, _omitFieldNames ? '' : 'end',
        enumValues: TraceSummary_End.values)
    ..aI(3, _omitFieldNames ? '' : 'sent', fieldType: $pb.PbFieldType.OU3)
    ..aOB(4, _omitFieldNames ? '' : 'firstLimitReached')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceSummary clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceSummary copyWith(void Function(TraceSummary) updates) =>
      super.copyWith((message) => updates(message as TraceSummary))
          as TraceSummary;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TraceSummary() / TraceSummary.new instead')
  static TraceSummary create() => TraceSummary._();
  static $pb.GeneratedMessage $_createMessage() => TraceSummary._();
  @$core.override
  TraceSummary createEmptyInstance() => TraceSummary._();
  @$core.pragma('dart2js:noInline')
  static TraceSummary getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TraceSummary>(
          TraceSummary.$_createMessage);
  static TraceSummary? _defaultInstance;

  /// the hops in their order, hop 0 first where the profile has a node, up to the hop that ended the way; where it
  /// did not end, up to the last that answered and the silent ones probed behind it
  @$pb.TagNumber(1)
  $pb.PbList<TraceHop> get hops => $_getList(0);

  @$pb.TagNumber(2)
  TraceSummary_End get end => $_getN(1);
  @$pb.TagNumber(2)
  set end(TraceSummary_End value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasEnd() => $_has(1);
  @$pb.TagNumber(2)
  void clearEnd() => $_clearField(2);

  /// the probes sent: hop 0's among them, and the one before the rounds (it opens what the first packet opens, and
  /// is in no hop's count)
  @$pb.TagNumber(3)
  $core.int get sent => $_getIZ(2);
  @$pb.TagNumber(3)
  set sent($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSent() => $_has(2);
  @$pb.TagNumber(3)
  void clearSent() => $_clearField(3);

  /// the destination answered a probe of the smallest hop limit there is: it is next to the node, or the node does
  /// not pass the hop limit on and every destination looks so
  @$pb.TagNumber(4)
  $core.bool get firstLimitReached => $_getBF(3);
  @$pb.TagNumber(4)
  set firstLimitReached($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFirstLimitReached() => $_has(3);
  @$pb.TagNumber(4)
  void clearFirstLimitReached() => $_clearField(4);
}

class TraceHop extends $pb.GeneratedMessage {
  factory TraceHop({
    $core.int? hop,
    $core.Iterable<TraceRouter>? routers,
    $core.int? sent,
    $core.int? answered,
    $fixnum.Int64? lastUs,
    $fixnum.Int64? avgUs,
    $fixnum.Int64? bestUs,
    $fixnum.Int64? worstUs,
    $fixnum.Int64? stddevUs,
  }) {
    final result = TraceHop._();
    if (hop != null) result.hop = hop;
    if (routers != null) result.routers.addAll(routers);
    if (sent != null) result.sent = sent;
    if (answered != null) result.answered = answered;
    if (lastUs != null) result.lastUs = lastUs;
    if (avgUs != null) result.avgUs = avgUs;
    if (bestUs != null) result.bestUs = bestUs;
    if (worstUs != null) result.worstUs = worstUs;
    if (stddevUs != null) result.stddevUs = stddevUs;
    return result;
  }

  TraceHop._();

  factory TraceHop.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceHop()..mergeFromBuffer(data, registry);
  factory TraceHop.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceHop()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TraceHop',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: TraceHop.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'hop', fieldType: $pb.PbFieldType.OU3)
    ..pPM<TraceRouter>(2, _omitFieldNames ? '' : 'routers',
        subBuilder: TraceRouter.$_createMessage)
    ..aI(3, _omitFieldNames ? '' : 'sent', fieldType: $pb.PbFieldType.OU3)
    ..aI(4, _omitFieldNames ? '' : 'answered', fieldType: $pb.PbFieldType.OU3)
    ..aInt64(5, _omitFieldNames ? '' : 'lastUs')
    ..aInt64(6, _omitFieldNames ? '' : 'avgUs')
    ..aInt64(7, _omitFieldNames ? '' : 'bestUs')
    ..aInt64(8, _omitFieldNames ? '' : 'worstUs')
    ..aInt64(9, _omitFieldNames ? '' : 'stddevUs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceHop clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceHop copyWith(void Function(TraceHop) updates) =>
      super.copyWith((message) => updates(message as TraceHop)) as TraceHop;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TraceHop() / TraceHop.new instead')
  static TraceHop create() => TraceHop._();
  static $pb.GeneratedMessage $_createMessage() => TraceHop._();
  @$core.override
  TraceHop createEmptyInstance() => TraceHop._();
  @$core.pragma('dart2js:noInline')
  static TraceHop getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TraceHop>(TraceHop.$_createMessage);
  static TraceHop? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get hop => $_getIZ(0);
  @$pb.TagNumber(1)
  set hop($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHop() => $_has(0);
  @$pb.TagNumber(1)
  void clearHop() => $_clearField(1);

  /// those who answered for this hop, in the order first seen: several where the way is balanced. None for a hop
  /// that kept silent, and for hop 0 of a node that sends the echoes itself (it shows no address)
  @$pb.TagNumber(2)
  $pb.PbList<TraceRouter> get routers => $_getList(1);

  /// the probes whose outcome is known, and those answered (by anyone, with anything). At the hop a router's refusal
  /// ends the way at: the probes of farther hops that it refused too
  @$pb.TagNumber(3)
  $core.int get sent => $_getIZ(2);
  @$pb.TagNumber(3)
  set sent($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSent() => $_has(2);
  @$pb.TagNumber(3)
  void clearSent() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get answered => $_getIZ(3);
  @$pb.TagNumber(4)
  set answered($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasAnswered() => $_has(3);
  @$pb.TagNumber(4)
  void clearAnswered() => $_clearField(4);

  /// the answers' round trips, in microseconds: the last, the mean, the least, the largest and the standard
  /// deviation; 0 where none came
  @$pb.TagNumber(5)
  $fixnum.Int64 get lastUs => $_getI64(4);
  @$pb.TagNumber(5)
  set lastUs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasLastUs() => $_has(4);
  @$pb.TagNumber(5)
  void clearLastUs() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get avgUs => $_getI64(5);
  @$pb.TagNumber(6)
  set avgUs($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAvgUs() => $_has(5);
  @$pb.TagNumber(6)
  void clearAvgUs() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get bestUs => $_getI64(6);
  @$pb.TagNumber(7)
  set bestUs($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasBestUs() => $_has(6);
  @$pb.TagNumber(7)
  void clearBestUs() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get worstUs => $_getI64(7);
  @$pb.TagNumber(8)
  set worstUs($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasWorstUs() => $_has(7);
  @$pb.TagNumber(8)
  void clearWorstUs() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get stddevUs => $_getI64(8);
  @$pb.TagNumber(9)
  set stddevUs($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasStddevUs() => $_has(8);
  @$pb.TagNumber(9)
  void clearStddevUs() => $_clearField(9);
}

class TraceRouter extends $pb.GeneratedMessage {
  factory TraceRouter({
    $core.String? address,
    $core.int? answers,
    PingProbe_Outcome? outcome,
    $core.int? code,
    $core.int? mtu,
  }) {
    final result = TraceRouter._();
    if (address != null) result.address = address;
    if (answers != null) result.answers = answers;
    if (outcome != null) result.outcome = outcome;
    if (code != null) result.code = code;
    if (mtu != null) result.mtu = mtu;
    return result;
  }

  TraceRouter._();

  factory TraceRouter.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceRouter()..mergeFromBuffer(data, registry);
  factory TraceRouter.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TraceRouter()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TraceRouter',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: TraceRouter.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'address')
    ..aI(2, _omitFieldNames ? '' : 'answers', fieldType: $pb.PbFieldType.OU3)
    ..aE<PingProbe_Outcome>(3, _omitFieldNames ? '' : 'outcome',
        enumValues: PingProbe_Outcome.values)
    ..aI(4, _omitFieldNames ? '' : 'code', fieldType: $pb.PbFieldType.OU3)
    ..aI(5, _omitFieldNames ? '' : 'mtu', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceRouter clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TraceRouter copyWith(void Function(TraceRouter) updates) =>
      super.copyWith((message) => updates(message as TraceRouter))
          as TraceRouter;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TraceRouter() / TraceRouter.new instead')
  static TraceRouter create() => TraceRouter._();
  static $pb.GeneratedMessage $_createMessage() => TraceRouter._();
  @$core.override
  TraceRouter createEmptyInstance() => TraceRouter._();
  @$core.pragma('dart2js:noInline')
  static TraceRouter getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TraceRouter>(
          TraceRouter.$_createMessage);
  static TraceRouter? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get address => $_getSZ(0);
  @$pb.TagNumber(1)
  set address($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAddress() => $_has(0);
  @$pb.TagNumber(1)
  void clearAddress() => $_clearField(1);

  /// its answers
  @$pb.TagNumber(2)
  $core.int get answers => $_getIZ(1);
  @$pb.TagNumber(2)
  set answers($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAnswers() => $_has(1);
  @$pb.TagNumber(2)
  void clearAnswers() => $_clearField(2);

  /// what it answered with: TIME_EXCEEDED, REPLY (the destination), UNREACHABLE with its code, TOO_BIG with its
  /// MTU. A router that answered a hop's probes with two of these is there twice
  @$pb.TagNumber(3)
  PingProbe_Outcome get outcome => $_getN(2);
  @$pb.TagNumber(3)
  set outcome(PingProbe_Outcome value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasOutcome() => $_has(2);
  @$pb.TagNumber(3)
  void clearOutcome() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get code => $_getIZ(3);
  @$pb.TagNumber(4)
  set code($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCode() => $_has(3);
  @$pb.TagNumber(4)
  void clearCode() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get mtu => $_getIZ(4);
  @$pb.TagNumber(5)
  set mtu($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasMtu() => $_has(4);
  @$pb.TagNumber(5)
  void clearMtu() => $_clearField(5);
}

class RouteTestRequest extends $pb.GeneratedMessage {
  factory RouteTestRequest({
    $core.String? network,
    $core.String? host,
    $core.int? port,
    $core.String? inbound,
    $core.bool? resolve,
  }) {
    final result = RouteTestRequest._();
    if (network != null) result.network = network;
    if (host != null) result.host = host;
    if (port != null) result.port = port;
    if (inbound != null) result.inbound = inbound;
    if (resolve != null) result.resolve = resolve;
    return result;
  }

  RouteTestRequest._();

  factory RouteTestRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteTestRequest()..mergeFromBuffer(data, registry);
  factory RouteTestRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteTestRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RouteTestRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RouteTestRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'network')
    ..aOS(2, _omitFieldNames ? '' : 'host')
    ..aI(3, _omitFieldNames ? '' : 'port', fieldType: $pb.PbFieldType.OU3)
    ..aOS(4, _omitFieldNames ? '' : 'inbound')
    ..aOB(5, _omitFieldNames ? '' : 'resolve')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestRequest copyWith(void Function(RouteTestRequest) updates) =>
      super.copyWith((message) => updates(message as RouteTestRequest))
          as RouteTestRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RouteTestRequest() / RouteTestRequest.new instead')
  static RouteTestRequest create() => RouteTestRequest._();
  static $pb.GeneratedMessage $_createMessage() => RouteTestRequest._();
  @$core.override
  RouteTestRequest createEmptyInstance() => RouteTestRequest._();
  @$core.pragma('dart2js:noInline')
  static RouteTestRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RouteTestRequest>(
          RouteTestRequest.$_createMessage);
  static RouteTestRequest? _defaultInstance;

  /// tcp (the default) or udp
  @$pb.TagNumber(1)
  $core.String get network => $_getSZ(0);
  @$pb.TagNumber(1)
  set network($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNetwork() => $_has(0);
  @$pb.TagNumber(1)
  void clearNetwork() => $_clearField(1);

  /// a domain or an address
  @$pb.TagNumber(2)
  $core.String get host => $_getSZ(1);
  @$pb.TagNumber(2)
  set host($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHost() => $_has(1);
  @$pb.TagNumber(2)
  void clearHost() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get port => $_getIZ(2);
  @$pb.TagNumber(3)
  set port($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPort() => $_has(2);
  @$pb.TagNumber(3)
  void clearPort() => $_clearField(3);

  /// the inbound's tag: tun-in (the default), mixed-in or another of the running core's
  @$pb.TagNumber(4)
  $core.String get inbound => $_getSZ(3);
  @$pb.TagNumber(4)
  set inbound($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasInbound() => $_has(3);
  @$pb.TagNumber(4)
  void clearInbound() => $_clearField(4);

  /// DNS queries allowed, through the core's DNS: an app's own query for a domain through the VPN, a resolve
  /// action's; they leave what a real query would (a fake address, a cache entry)
  @$pb.TagNumber(5)
  $core.bool get resolve => $_getBF(4);
  @$pb.TagNumber(5)
  set resolve($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasResolve() => $_has(4);
  @$pb.TagNumber(5)
  void clearResolve() => $_clearField(5);
}

/// A rule the connection matched on its way.
class RouteTestStep extends $pb.GeneratedMessage {
  factory RouteTestStep({
    $core.int? index,
    $core.String? rule,
    $core.String? action,
    $core.Iterable<$core.String>? resolved,
    $core.String? note,
  }) {
    final result = RouteTestStep._();
    if (index != null) result.index = index;
    if (rule != null) result.rule = rule;
    if (action != null) result.action = action;
    if (resolved != null) result.resolved.addAll(resolved);
    if (note != null) result.note = note;
    return result;
  }

  RouteTestStep._();

  factory RouteTestStep.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteTestStep()..mergeFromBuffer(data, registry);
  factory RouteTestStep.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteTestStep()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RouteTestStep',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RouteTestStep.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'index')
    ..aOS(2, _omitFieldNames ? '' : 'rule')
    ..aOS(3, _omitFieldNames ? '' : 'action')
    ..pPS(4, _omitFieldNames ? '' : 'resolved')
    ..aOS(5, _omitFieldNames ? '' : 'note')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestStep clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestStep copyWith(void Function(RouteTestStep) updates) =>
      super.copyWith((message) => updates(message as RouteTestStep))
          as RouteTestStep;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RouteTestStep() / RouteTestStep.new instead')
  static RouteTestStep create() => RouteTestStep._();
  static $pb.GeneratedMessage $_createMessage() => RouteTestStep._();
  @$core.override
  RouteTestStep createEmptyInstance() => RouteTestStep._();
  @$core.pragma('dart2js:noInline')
  static RouteTestStep getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RouteTestStep>(
          RouteTestStep.$_createMessage);
  static RouteTestStep? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get index => $_getIZ(0);
  @$pb.TagNumber(1)
  set index($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIndex() => $_has(0);
  @$pb.TagNumber(1)
  void clearIndex() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get rule => $_getSZ(1);
  @$pb.TagNumber(2)
  set rule($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRule() => $_has(1);
  @$pb.TagNumber(2)
  void clearRule() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get action => $_getSZ(2);
  @$pb.TagNumber(3)
  set action($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAction() => $_has(2);
  @$pb.TagNumber(3)
  void clearAction() => $_clearField(3);

  /// a resolve action's addresses
  @$pb.TagNumber(4)
  $pb.PbList<$core.String> get resolved => $_getList(3);

  /// what the action did, or what of it was taken on trust
  @$pb.TagNumber(5)
  $core.String get note => $_getSZ(4);
  @$pb.TagNumber(5)
  set note($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasNote() => $_has(4);
  @$pb.TagNumber(5)
  void clearNote() => $_clearField(5);
}

class RouteTestResult extends $pb.GeneratedMessage {
  factory RouteTestResult({
    $core.int? index,
    $core.String? rule,
    $core.String? action,
    $core.String? outbound,
    $core.String? error,
    $core.String? destination,
    $core.bool? fakeIp,
    $core.Iterable<$core.String>? resolved,
    $core.Iterable<$core.String>? notes,
    $core.Iterable<RouteTestStep>? steps,
  }) {
    final result = RouteTestResult._();
    if (index != null) result.index = index;
    if (rule != null) result.rule = rule;
    if (action != null) result.action = action;
    if (outbound != null) result.outbound = outbound;
    if (error != null) result.error = error;
    if (destination != null) result.destination = destination;
    if (fakeIp != null) result.fakeIp = fakeIp;
    if (resolved != null) result.resolved.addAll(resolved);
    if (notes != null) result.notes.addAll(notes);
    if (steps != null) result.steps.addAll(steps);
    return result;
  }

  RouteTestResult._();

  factory RouteTestResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteTestResult()..mergeFromBuffer(data, registry);
  factory RouteTestResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RouteTestResult()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RouteTestResult',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RouteTestResult.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'index')
    ..aOS(2, _omitFieldNames ? '' : 'rule')
    ..aOS(3, _omitFieldNames ? '' : 'action')
    ..aOS(4, _omitFieldNames ? '' : 'outbound')
    ..aOS(5, _omitFieldNames ? '' : 'error')
    ..aOS(6, _omitFieldNames ? '' : 'destination')
    ..aOB(7, _omitFieldNames ? '' : 'fakeIp')
    ..pPS(8, _omitFieldNames ? '' : 'resolved')
    ..pPS(9, _omitFieldNames ? '' : 'notes')
    ..pPM<RouteTestStep>(10, _omitFieldNames ? '' : 'steps',
        subBuilder: RouteTestStep.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestResult copyWith(void Function(RouteTestResult) updates) =>
      super.copyWith((message) => updates(message as RouteTestResult))
          as RouteTestResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RouteTestResult() / RouteTestResult.new instead')
  static RouteTestResult create() => RouteTestResult._();
  static $pb.GeneratedMessage $_createMessage() => RouteTestResult._();
  @$core.override
  RouteTestResult createEmptyInstance() => RouteTestResult._();
  @$core.pragma('dart2js:noInline')
  static RouteTestResult getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RouteTestResult>(
          RouteTestResult.$_createMessage);
  static RouteTestResult? _defaultInstance;

  /// the rule that decided; -1: none, the final outbound took it (or a lookup before the rules failed)
  @$pb.TagNumber(1)
  $core.int get index => $_getIZ(0);
  @$pb.TagNumber(1)
  set index($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIndex() => $_has(0);
  @$pb.TagNumber(1)
  void clearIndex() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get rule => $_getSZ(1);
  @$pb.TagNumber(2)
  set rule($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRule() => $_has(1);
  @$pb.TagNumber(2)
  void clearRule() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get action => $_getSZ(2);
  @$pb.TagNumber(3)
  set action($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAction() => $_has(2);
  @$pb.TagNumber(3)
  void clearAction() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get outbound => $_getSZ(3);
  @$pb.TagNumber(4)
  set outbound($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasOutbound() => $_has(3);
  @$pb.TagNumber(4)
  void clearOutbound() => $_clearField(4);

  /// a lookup the connection cannot do without failed, and it goes nowhere
  @$pb.TagNumber(5)
  $core.String get error => $_getSZ(4);
  @$pb.TagNumber(5)
  set error($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasError() => $_has(4);
  @$pb.TagNumber(5)
  void clearError() => $_clearField(5);

  /// the connection as the rules first saw it
  @$pb.TagNumber(6)
  $core.String get destination => $_getSZ(5);
  @$pb.TagNumber(6)
  set destination($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDestination() => $_has(5);
  @$pb.TagNumber(6)
  void clearDestination() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get fakeIp => $_getBF(6);
  @$pb.TagNumber(7)
  set fakeIp($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasFakeIp() => $_has(6);
  @$pb.TagNumber(7)
  void clearFakeIp() => $_clearField(7);

  /// what the core's DNS answered the app's own query through the VPN
  @$pb.TagNumber(8)
  $pb.PbList<$core.String> get resolved => $_getList(7);

  /// what the rules did not see as they would see a real connection
  @$pb.TagNumber(9)
  $pb.PbList<$core.String> get notes => $_getList(8);

  @$pb.TagNumber(10)
  $pb.PbList<RouteTestStep> get steps => $_getList(9);
}

class WatchRequest extends $pb.GeneratedMessage {
  factory WatchRequest() => WatchRequest._();

  WatchRequest._();

  factory WatchRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WatchRequest()..mergeFromBuffer(data, registry);
  factory WatchRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      WatchRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WatchRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: WatchRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WatchRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WatchRequest copyWith(void Function(WatchRequest) updates) =>
      super.copyWith((message) => updates(message as WatchRequest))
          as WatchRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use WatchRequest() / WatchRequest.new instead')
  static WatchRequest create() => WatchRequest._();
  static $pb.GeneratedMessage $_createMessage() => WatchRequest._();
  @$core.override
  WatchRequest createEmptyInstance() => WatchRequest._();
  @$core.pragma('dart2js:noInline')
  static WatchRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WatchRequest>(
          WatchRequest.$_createMessage);
  static WatchRequest? _defaultInstance;
}

/// What one write changed, or a task's result.
class Change extends $pb.GeneratedMessage {
  factory Change({
    $fixnum.Int64? revision,
    $core.bool? reset,
    Change_Kind? kind,
    $core.Iterable<$fixnum.Int64>? ids,
    TaskProgress? task,
  }) {
    final result = Change._();
    if (revision != null) result.revision = revision;
    if (reset != null) result.reset = reset;
    if (kind != null) result.kind = kind;
    if (ids != null) result.ids.addAll(ids);
    if (task != null) result.task = task;
    return result;
  }

  Change._();

  factory Change.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Change()..mergeFromBuffer(data, registry);
  factory Change.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Change()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Change',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Change.$_createMessage)
    ..a<$fixnum.Int64>(
        1, _omitFieldNames ? '' : 'revision', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aOB(2, _omitFieldNames ? '' : 'reset')
    ..aE<Change_Kind>(3, _omitFieldNames ? '' : 'kind',
        enumValues: Change_Kind.values)
    ..p<$fixnum.Int64>(4, _omitFieldNames ? '' : 'ids', $pb.PbFieldType.K6)
    ..aOM<TaskProgress>(5, _omitFieldNames ? '' : 'task',
        subBuilder: TaskProgress.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Change clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Change copyWith(void Function(Change) updates) =>
      super.copyWith((message) => updates(message as Change)) as Change;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Change() / Change.new instead')
  static Change create() => Change._();
  static $pb.GeneratedMessage $_createMessage() => Change._();
  @$core.override
  Change createEmptyInstance() => Change._();
  @$core.pragma('dart2js:noInline')
  static Change getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Change>(Change.$_createMessage);
  static Change? _defaultInstance;

  /// grows with each change from the daemon's start; a reset's is the revision now
  @$pb.TagNumber(1)
  $fixnum.Int64 get revision => $_getI64(0);
  @$pb.TagNumber(1)
  set revision($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRevision() => $_has(0);
  @$pb.TagNumber(1)
  void clearRevision() => $_clearField(1);

  /// read again all that is shown: the first message, and where changes were lost
  @$pb.TagNumber(2)
  $core.bool get reset => $_getBF(1);
  @$pb.TagNumber(2)
  set reset($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReset() => $_has(1);
  @$pb.TagNumber(2)
  void clearReset() => $_clearField(2);

  @$pb.TagNumber(3)
  Change_Kind get kind => $_getN(2);
  @$pb.TagNumber(3)
  set kind(Change_Kind value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasKind() => $_has(2);
  @$pb.TagNumber(3)
  void clearKind() => $_clearField(3);

  /// what changed: added, changed or removed; empty: the whole kind
  @$pb.TagNumber(4)
  $pb.PbList<$fixnum.Int64> get ids => $_getList(3);

  /// the task's result, with kind TASK
  @$pb.TagNumber(5)
  TaskProgress get task => $_getN(4);
  @$pb.TagNumber(5)
  set task(TaskProgress value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasTask() => $_has(4);
  @$pb.TagNumber(5)
  void clearTask() => $_clearField(5);
  @$pb.TagNumber(5)
  TaskProgress ensureTask() => $_ensure(4);
}

/// A task of the daemon's (an import): its steps, then its result. A task goes on to its end without the stream that
/// asked for it; its result comes in Watch too.
class TaskProgress extends $pb.GeneratedMessage {
  factory TaskProgress({
    $core.String? taskId,
    $core.String? line,
    $core.bool? done,
    $core.int? code,
    $core.String? error,
    PinNeeded? pin,
    $core.Iterable<$fixnum.Int64>? ids,
    $fixnum.Int64? groupId,
    $core.String? nodeId,
    ProfileTest? test,
  }) {
    final result = TaskProgress._();
    if (taskId != null) result.taskId = taskId;
    if (line != null) result.line = line;
    if (done != null) result.done = done;
    if (code != null) result.code = code;
    if (error != null) result.error = error;
    if (pin != null) result.pin = pin;
    if (ids != null) result.ids.addAll(ids);
    if (groupId != null) result.groupId = groupId;
    if (nodeId != null) result.nodeId = nodeId;
    if (test != null) result.test = test;
    return result;
  }

  TaskProgress._();

  factory TaskProgress.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TaskProgress()..mergeFromBuffer(data, registry);
  factory TaskProgress.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TaskProgress()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TaskProgress',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: TaskProgress.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'taskId')
    ..aOS(2, _omitFieldNames ? '' : 'line')
    ..aOB(3, _omitFieldNames ? '' : 'done')
    ..aI(4, _omitFieldNames ? '' : 'code')
    ..aOS(5, _omitFieldNames ? '' : 'error')
    ..aOM<PinNeeded>(6, _omitFieldNames ? '' : 'pin',
        subBuilder: PinNeeded.$_createMessage)
    ..p<$fixnum.Int64>(7, _omitFieldNames ? '' : 'ids', $pb.PbFieldType.K6)
    ..aInt64(8, _omitFieldNames ? '' : 'groupId')
    ..aOS(9, _omitFieldNames ? '' : 'nodeId')
    ..aOM<ProfileTest>(10, _omitFieldNames ? '' : 'test',
        subBuilder: ProfileTest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TaskProgress clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TaskProgress copyWith(void Function(TaskProgress) updates) =>
      super.copyWith((message) => updates(message as TaskProgress))
          as TaskProgress;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TaskProgress() / TaskProgress.new instead')
  static TaskProgress create() => TaskProgress._();
  static $pb.GeneratedMessage $_createMessage() => TaskProgress._();
  @$core.override
  TaskProgress createEmptyInstance() => TaskProgress._();
  @$core.pragma('dart2js:noInline')
  static TaskProgress getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TaskProgress>(
          TaskProgress.$_createMessage);
  static TaskProgress? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get taskId => $_getSZ(0);
  @$pb.TagNumber(1)
  set taskId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTaskId() => $_has(0);
  @$pb.TagNumber(1)
  void clearTaskId() => $_clearField(1);

  /// a line for the user
  @$pb.TagNumber(2)
  $core.String get line => $_getSZ(1);
  @$pb.TagNumber(2)
  set line($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLine() => $_has(1);
  @$pb.TagNumber(2)
  void clearLine() => $_clearField(2);

  /// the result
  @$pb.TagNumber(3)
  $core.bool get done => $_getBF(2);
  @$pb.TagNumber(3)
  set done($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDone() => $_has(2);
  @$pb.TagNumber(3)
  void clearDone() => $_clearField(3);

  /// the result's gRPC code: 0 done, else what error says
  @$pb.TagNumber(4)
  $core.int get code => $_getIZ(3);
  @$pb.TagNumber(4)
  set code($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCode() => $_has(3);
  @$pb.TagNumber(4)
  void clearCode() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get error => $_getSZ(4);
  @$pb.TagNumber(5)
  set error($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasError() => $_has(4);
  @$pb.TagNumber(5)
  void clearError() => $_clearField(5);

  /// an invite's import that needs its PIN (D-ADD-06): asked of the user, then Import again with it
  @$pb.TagNumber(6)
  PinNeeded get pin => $_getN(5);
  @$pb.TagNumber(6)
  set pin(PinNeeded value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasPin() => $_has(5);
  @$pb.TagNumber(6)
  void clearPin() => $_clearField(6);
  @$pb.TagNumber(6)
  PinNeeded ensurePin() => $_ensure(5);

  /// what the task added or changed: the profiles an import or an update added
  @$pb.TagNumber(7)
  $pb.PbList<$fixnum.Int64> get ids => $_getList(6);

  /// the subscription's group the task made or updated, a node's too
  @$pb.TagNumber(8)
  $fixnum.Int64 get groupId => $_getI64(7);
  @$pb.TagNumber(8)
  set groupId($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasGroupId() => $_has(7);
  @$pb.TagNumber(8)
  void clearGroupId() => $_clearField(8);

  /// the raycontrol node the task imported or updated
  @$pb.TagNumber(9)
  $core.String get nodeId => $_getSZ(8);
  @$pb.TagNumber(9)
  set nodeId($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasNodeId() => $_has(8);
  @$pb.TagNumber(9)
  void clearNodeId() => $_clearField(9);

  /// a profile's test, a step of TestProfiles
  @$pb.TagNumber(10)
  ProfileTest get test => $_getN(9);
  @$pb.TagNumber(10)
  set test(ProfileTest value) => $_setField(10, value);
  @$pb.TagNumber(10)
  $core.bool hasTest() => $_has(9);
  @$pb.TagNumber(10)
  void clearTest() => $_clearField(10);
  @$pb.TagNumber(10)
  ProfileTest ensureTest() => $_ensure(9);
}

/// An invite asks for its PIN: 6 digits the user got from the node's administrator by another way.
class PinNeeded extends $pb.GeneratedMessage {
  factory PinNeeded({
    $core.String? host,
    $core.int? left,
    $core.bool? wrong,
  }) {
    final result = PinNeeded._();
    if (host != null) result.host = host;
    if (left != null) result.left = left;
    if (wrong != null) result.wrong = wrong;
    return result;
  }

  PinNeeded._();

  factory PinNeeded.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PinNeeded()..mergeFromBuffer(data, registry);
  factory PinNeeded.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PinNeeded()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PinNeeded',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: PinNeeded.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'host')
    ..aI(2, _omitFieldNames ? '' : 'left')
    ..aOB(3, _omitFieldNames ? '' : 'wrong')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PinNeeded clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PinNeeded copyWith(void Function(PinNeeded) updates) =>
      super.copyWith((message) => updates(message as PinNeeded)) as PinNeeded;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PinNeeded() / PinNeeded.new instead')
  static PinNeeded create() => PinNeeded._();
  static $pb.GeneratedMessage $_createMessage() => PinNeeded._();
  @$core.override
  PinNeeded createEmptyInstance() => PinNeeded._();
  @$core.pragma('dart2js:noInline')
  static PinNeeded getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PinNeeded>(PinNeeded.$_createMessage);
  static PinNeeded? _defaultInstance;

  /// the node's host, as the invite names it
  @$pb.TagNumber(1)
  $core.String get host => $_getSZ(0);
  @$pb.TagNumber(1)
  set host($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHost() => $_has(0);
  @$pb.TagNumber(1)
  void clearHost() => $_clearField(1);

  /// the tries the invite has left; -1: not known yet (the invite says it needs one, nothing was sent)
  @$pb.TagNumber(2)
  $core.int get left => $_getIZ(1);
  @$pb.TagNumber(2)
  set left($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLeft() => $_has(1);
  @$pb.TagNumber(2)
  void clearLeft() => $_clearField(2);

  /// the PIN sent was wrong
  @$pb.TagNumber(3)
  $core.bool get wrong => $_getBF(2);
  @$pb.TagNumber(3)
  set wrong($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasWrong() => $_has(2);
  @$pb.TagNumber(3)
  void clearWrong() => $_clearField(3);
}

class Group extends $pb.GeneratedMessage {
  factory Group({
    $fixnum.Int64? id,
    $fixnum.Int64? order,
    $core.String? name,
    $core.bool? ungrouped,
    Group_Type? type,
    $core.int? profiles,
    Subscription? subscription,
    $core.String? nodeId,
    $core.bool? autoSelect,
    $fixnum.Int64? frontProxy,
    $fixnum.Int64? landingProxy,
  }) {
    final result = Group._();
    if (id != null) result.id = id;
    if (order != null) result.order = order;
    if (name != null) result.name = name;
    if (ungrouped != null) result.ungrouped = ungrouped;
    if (type != null) result.type = type;
    if (profiles != null) result.profiles = profiles;
    if (subscription != null) result.subscription = subscription;
    if (nodeId != null) result.nodeId = nodeId;
    if (autoSelect != null) result.autoSelect = autoSelect;
    if (frontProxy != null) result.frontProxy = frontProxy;
    if (landingProxy != null) result.landingProxy = landingProxy;
    return result;
  }

  Group._();

  factory Group.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Group()..mergeFromBuffer(data, registry);
  factory Group.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Group()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Group',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Group.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'order')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOB(4, _omitFieldNames ? '' : 'ungrouped')
    ..aE<Group_Type>(5, _omitFieldNames ? '' : 'type',
        enumValues: Group_Type.values)
    ..aI(6, _omitFieldNames ? '' : 'profiles')
    ..aOM<Subscription>(7, _omitFieldNames ? '' : 'subscription',
        subBuilder: Subscription.$_createMessage)
    ..aOS(8, _omitFieldNames ? '' : 'nodeId')
    ..aOB(9, _omitFieldNames ? '' : 'autoSelect')
    ..aInt64(10, _omitFieldNames ? '' : 'frontProxy')
    ..aInt64(11, _omitFieldNames ? '' : 'landingProxy')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Group clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Group copyWith(void Function(Group) updates) =>
      super.copyWith((message) => updates(message as Group)) as Group;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Group() / Group.new instead')
  static Group create() => Group._();
  static $pb.GeneratedMessage $_createMessage() => Group._();
  @$core.override
  Group createEmptyInstance() => Group._();
  @$core.pragma('dart2js:noInline')
  static Group getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Group>(Group.$_createMessage);
  static Group? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get order => $_getI64(1);
  @$pb.TagNumber(2)
  set order($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOrder() => $_has(1);
  @$pb.TagNumber(2)
  void clearOrder() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  /// the default group, made with the store: an import with no group goes there; it is not deleted
  @$pb.TagNumber(4)
  $core.bool get ungrouped => $_getBF(3);
  @$pb.TagNumber(4)
  set ungrouped($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUngrouped() => $_has(3);
  @$pb.TagNumber(4)
  void clearUngrouped() => $_clearField(4);

  @$pb.TagNumber(5)
  Group_Type get type => $_getN(4);
  @$pb.TagNumber(5)
  set type(Group_Type value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasType() => $_has(4);
  @$pb.TagNumber(5)
  void clearType() => $_clearField(5);

  /// how many profiles it has; not saved
  @$pb.TagNumber(6)
  $core.int get profiles => $_getIZ(5);
  @$pb.TagNumber(6)
  set profiles($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasProfiles() => $_has(5);
  @$pb.TagNumber(6)
  void clearProfiles() => $_clearField(6);

  /// a subscription's group's
  @$pb.TagNumber(7)
  Subscription get subscription => $_getN(6);
  @$pb.TagNumber(7)
  set subscription(Subscription value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasSubscription() => $_has(6);
  @$pb.TagNumber(7)
  void clearSubscription() => $_clearField(7);
  @$pb.TagNumber(7)
  Subscription ensureSubscription() => $_ensure(6);

  /// a raycontrol node's group: its profiles are the node's subscription's, which only its updates change
  @$pb.TagNumber(8)
  $core.String get nodeId => $_getSZ(7);
  @$pb.TagNumber(8)
  set nodeId($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasNodeId() => $_has(7);
  @$pb.TagNumber(8)
  void clearNodeId() => $_clearField(8);

  /// Connect with a profile of the group takes all of it: the core tests them every 3 minutes (connection_test_url)
  /// and goes through the one that answers soonest. Left out are those this computer cannot use (a plugin's, one whose
  /// secrets were sealed elsewhere, a whole config). Taken by the next Connect. SaveGroup with it absent leaves it
  @$pb.TagNumber(9)
  $core.bool get autoSelect => $_getBF(8);
  @$pb.TagNumber(9)
  set autoSelect($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasAutoSelect() => $_has(8);
  @$pb.TagNumber(9)
  void clearAutoSelect() => $_clearField(9);

  /// profiles every connection of the group goes through (24): one before its own server, which this computer then dials
  /// in its place, and one after it, which the traffic leaves from; 0 for none. A single server each, no chain and no
  /// whole config (INVALID_ARGUMENT). One deleted since stays named, and Connect is refused until another is chosen. Taken
  /// by the next Connect. SaveGroup with one absent leaves it
  @$pb.TagNumber(10)
  $fixnum.Int64 get frontProxy => $_getI64(9);
  @$pb.TagNumber(10)
  set frontProxy($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasFrontProxy() => $_has(9);
  @$pb.TagNumber(10)
  void clearFrontProxy() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get landingProxy => $_getI64(10);
  @$pb.TagNumber(11)
  set landingProxy($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasLandingProxy() => $_has(10);
  @$pb.TagNumber(11)
  void clearLandingProxy() => $_clearField(11);
}

/// A group's subscription (the app's SubscriptionBean). The settings are the user's; what an update says is read only.
class Subscription extends $pb.GeneratedMessage {
  factory Subscription({
    $core.String? link,
    $core.bool? deduplication,
    $core.bool? forceResolve,
    $core.bool? updateWhenConnectedOnly,
    $core.String? customUserAgent,
    $core.bool? autoUpdate,
    $core.int? autoUpdateDelay,
    $fixnum.Int64? lastUpdated,
    $fixnum.Int64? used,
    $fixnum.Int64? total,
    $fixnum.Int64? expire,
    $core.String? announce,
    $core.bool? updating,
  }) {
    final result = Subscription._();
    if (link != null) result.link = link;
    if (deduplication != null) result.deduplication = deduplication;
    if (forceResolve != null) result.forceResolve = forceResolve;
    if (updateWhenConnectedOnly != null)
      result.updateWhenConnectedOnly = updateWhenConnectedOnly;
    if (customUserAgent != null) result.customUserAgent = customUserAgent;
    if (autoUpdate != null) result.autoUpdate = autoUpdate;
    if (autoUpdateDelay != null) result.autoUpdateDelay = autoUpdateDelay;
    if (lastUpdated != null) result.lastUpdated = lastUpdated;
    if (used != null) result.used = used;
    if (total != null) result.total = total;
    if (expire != null) result.expire = expire;
    if (announce != null) result.announce = announce;
    if (updating != null) result.updating = updating;
    return result;
  }

  Subscription._();

  factory Subscription.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Subscription()..mergeFromBuffer(data, registry);
  factory Subscription.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Subscription()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Subscription',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Subscription.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'link')
    ..aOB(2, _omitFieldNames ? '' : 'deduplication')
    ..aOB(3, _omitFieldNames ? '' : 'forceResolve')
    ..aOB(4, _omitFieldNames ? '' : 'updateWhenConnectedOnly')
    ..aOS(5, _omitFieldNames ? '' : 'customUserAgent')
    ..aOB(6, _omitFieldNames ? '' : 'autoUpdate')
    ..aI(7, _omitFieldNames ? '' : 'autoUpdateDelay')
    ..aInt64(8, _omitFieldNames ? '' : 'lastUpdated')
    ..aInt64(9, _omitFieldNames ? '' : 'used')
    ..aInt64(10, _omitFieldNames ? '' : 'total')
    ..aInt64(11, _omitFieldNames ? '' : 'expire')
    ..aOS(12, _omitFieldNames ? '' : 'announce')
    ..aOB(13, _omitFieldNames ? '' : 'updating')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Subscription clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Subscription copyWith(void Function(Subscription) updates) =>
      super.copyWith((message) => updates(message as Subscription))
          as Subscription;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Subscription() / Subscription.new instead')
  static Subscription create() => Subscription._();
  static $pb.GeneratedMessage $_createMessage() => Subscription._();
  @$core.override
  Subscription createEmptyInstance() => Subscription._();
  @$core.pragma('dart2js:noInline')
  static Subscription getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<Subscription>(
          Subscription.$_createMessage);
  static Subscription? _defaultInstance;

  /// the address the profiles are fetched from: http or https; empty where it was sealed on another machine and is
  /// to be given again
  @$pb.TagNumber(1)
  $core.String get link => $_getSZ(0);
  @$pb.TagNumber(1)
  set link($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLink() => $_has(0);
  @$pb.TagNumber(1)
  void clearLink() => $_clearField(1);

  /// one profile of each server
  @$pb.TagNumber(2)
  $core.bool get deduplication => $_getBF(1);
  @$pb.TagNumber(2)
  set deduplication($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDeduplication() => $_has(1);
  @$pb.TagNumber(2)
  void clearDeduplication() => $_clearField(2);

  /// the servers' names resolved at each update
  @$pb.TagNumber(3)
  $core.bool get forceResolve => $_getBF(2);
  @$pb.TagNumber(3)
  set forceResolve($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasForceResolve() => $_has(2);
  @$pb.TagNumber(3)
  void clearForceResolve() => $_clearField(3);

  /// the timed update waits for a connection
  @$pb.TagNumber(4)
  $core.bool get updateWhenConnectedOnly => $_getBF(3);
  @$pb.TagNumber(4)
  set updateWhenConnectedOnly($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUpdateWhenConnectedOnly() => $_has(3);
  @$pb.TagNumber(4)
  void clearUpdateWhenConnectedOnly() => $_clearField(4);

  /// the User-Agent the provider is asked with; empty: the app's
  @$pb.TagNumber(5)
  $core.String get customUserAgent => $_getSZ(4);
  @$pb.TagNumber(5)
  set customUserAgent($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCustomUserAgent() => $_has(4);
  @$pb.TagNumber(5)
  void clearCustomUserAgent() => $_clearField(5);

  /// the timed update, every auto_update_delay minutes (at least 15; a day by default); the provider's interval turns
  /// it on at the first update
  @$pb.TagNumber(6)
  $core.bool get autoUpdate => $_getBF(5);
  @$pb.TagNumber(6)
  set autoUpdate($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAutoUpdate() => $_has(5);
  @$pb.TagNumber(6)
  void clearAutoUpdate() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get autoUpdateDelay => $_getIZ(6);
  @$pb.TagNumber(7)
  set autoUpdateDelay($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasAutoUpdateDelay() => $_has(6);
  @$pb.TagNumber(7)
  void clearAutoUpdateDelay() => $_clearField(7);

  /// read only, from the updates: the last one's time (unix seconds, 0 for none); the traffic used and allowed
  /// (bytes) and the expiry (unix seconds) the provider said, 0 for unknown; the provider's announcement
  @$pb.TagNumber(8)
  $fixnum.Int64 get lastUpdated => $_getI64(7);
  @$pb.TagNumber(8)
  set lastUpdated($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasLastUpdated() => $_has(7);
  @$pb.TagNumber(8)
  void clearLastUpdated() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get used => $_getI64(8);
  @$pb.TagNumber(9)
  set used($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasUsed() => $_has(8);
  @$pb.TagNumber(9)
  void clearUsed() => $_clearField(9);

  @$pb.TagNumber(10)
  $fixnum.Int64 get total => $_getI64(9);
  @$pb.TagNumber(10)
  set total($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasTotal() => $_has(9);
  @$pb.TagNumber(10)
  void clearTotal() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get expire => $_getI64(10);
  @$pb.TagNumber(11)
  set expire($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasExpire() => $_has(10);
  @$pb.TagNumber(11)
  void clearExpire() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get announce => $_getSZ(11);
  @$pb.TagNumber(12)
  set announce($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasAnnounce() => $_has(11);
  @$pb.TagNumber(12)
  void clearAnnounce() => $_clearField(12);

  /// an update of it runs now
  @$pb.TagNumber(13)
  $core.bool get updating => $_getBF(12);
  @$pb.TagNumber(13)
  set updating($core.bool value) => $_setBool(12, value);
  @$pb.TagNumber(13)
  $core.bool hasUpdating() => $_has(12);
  @$pb.TagNumber(13)
  void clearUpdating() => $_clearField(13);
}

class RefreshRequest extends $pb.GeneratedMessage {
  factory RefreshRequest({
    $fixnum.Int64? groupId,
    $core.String? nodeId,
  }) {
    final result = RefreshRequest._();
    if (groupId != null) result.groupId = groupId;
    if (nodeId != null) result.nodeId = nodeId;
    return result;
  }

  RefreshRequest._();

  factory RefreshRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RefreshRequest()..mergeFromBuffer(data, registry);
  factory RefreshRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RefreshRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RefreshRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RefreshRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'groupId')
    ..aOS(2, _omitFieldNames ? '' : 'nodeId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RefreshRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RefreshRequest copyWith(void Function(RefreshRequest) updates) =>
      super.copyWith((message) => updates(message as RefreshRequest))
          as RefreshRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RefreshRequest() / RefreshRequest.new instead')
  static RefreshRequest create() => RefreshRequest._();
  static $pb.GeneratedMessage $_createMessage() => RefreshRequest._();
  @$core.override
  RefreshRequest createEmptyInstance() => RefreshRequest._();
  @$core.pragma('dart2js:noInline')
  static RefreshRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RefreshRequest>(
          RefreshRequest.$_createMessage);
  static RefreshRequest? _defaultInstance;

  /// the subscription's group (a node's group: its node); 0 with no node_id: every subscription's
  @$pb.TagNumber(1)
  $fixnum.Int64 get groupId => $_getI64(0);
  @$pb.TagNumber(1)
  set groupId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGroupId() => $_has(0);
  @$pb.TagNumber(1)
  void clearGroupId() => $_clearField(1);

  /// a raycontrol node (D-NODE-02): its subscription
  @$pb.TagNumber(2)
  $core.String get nodeId => $_getSZ(1);
  @$pb.TagNumber(2)
  set nodeId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNodeId() => $_has(1);
  @$pb.TagNumber(2)
  void clearNodeId() => $_clearField(2);
}

class GroupId extends $pb.GeneratedMessage {
  factory GroupId({
    $fixnum.Int64? id,
  }) {
    final result = GroupId._();
    if (id != null) result.id = id;
    return result;
  }

  GroupId._();

  factory GroupId.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupId()..mergeFromBuffer(data, registry);
  factory GroupId.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupId()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GroupId',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: GroupId.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupId clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupId copyWith(void Function(GroupId) updates) =>
      super.copyWith((message) => updates(message as GroupId)) as GroupId;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GroupId() / GroupId.new instead')
  static GroupId create() => GroupId._();
  static $pb.GeneratedMessage $_createMessage() => GroupId._();
  @$core.override
  GroupId createEmptyInstance() => GroupId._();
  @$core.pragma('dart2js:noInline')
  static GroupId getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GroupId>(GroupId.$_createMessage);
  static GroupId? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class GroupList extends $pb.GeneratedMessage {
  factory GroupList({
    $core.Iterable<Group>? groups,
  }) {
    final result = GroupList._();
    if (groups != null) result.groups.addAll(groups);
    return result;
  }

  GroupList._();

  factory GroupList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupList()..mergeFromBuffer(data, registry);
  factory GroupList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      GroupList()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GroupList',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: GroupList.$_createMessage)
    ..pPM<Group>(1, _omitFieldNames ? '' : 'groups',
        subBuilder: Group.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GroupList copyWith(void Function(GroupList) updates) =>
      super.copyWith((message) => updates(message as GroupList)) as GroupList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use GroupList() / GroupList.new instead')
  static GroupList create() => GroupList._();
  static $pb.GeneratedMessage $_createMessage() => GroupList._();
  @$core.override
  GroupList createEmptyInstance() => GroupList._();
  @$core.pragma('dart2js:noInline')
  static GroupList getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GroupList>(GroupList.$_createMessage);
  static GroupList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Group> get groups => $_getList(0);
}

class ListProfilesRequest extends $pb.GeneratedMessage {
  factory ListProfilesRequest({
    $fixnum.Int64? groupId,
  }) {
    final result = ListProfilesRequest._();
    if (groupId != null) result.groupId = groupId;
    return result;
  }

  ListProfilesRequest._();

  factory ListProfilesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListProfilesRequest()..mergeFromBuffer(data, registry);
  factory ListProfilesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListProfilesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListProfilesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ListProfilesRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'groupId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListProfilesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListProfilesRequest copyWith(void Function(ListProfilesRequest) updates) =>
      super.copyWith((message) => updates(message as ListProfilesRequest))
          as ListProfilesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core
      .Deprecated('Use ListProfilesRequest() / ListProfilesRequest.new instead')
  static ListProfilesRequest create() => ListProfilesRequest._();
  static $pb.GeneratedMessage $_createMessage() => ListProfilesRequest._();
  @$core.override
  ListProfilesRequest createEmptyInstance() => ListProfilesRequest._();
  @$core.pragma('dart2js:noInline')
  static ListProfilesRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListProfilesRequest>(
          ListProfilesRequest.$_createMessage);
  static ListProfilesRequest? _defaultInstance;

  /// 0: every group's
  @$pb.TagNumber(1)
  $fixnum.Int64 get groupId => $_getI64(0);
  @$pb.TagNumber(1)
  set groupId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGroupId() => $_has(0);
  @$pb.TagNumber(1)
  void clearGroupId() => $_clearField(1);
}

class Profile extends $pb.GeneratedMessage {
  factory Profile({
    $fixnum.Int64? id,
    $fixnum.Int64? groupId,
    $fixnum.Int64? order,
    $core.String? type,
    $core.String? name,
    $core.String? address,
    $core.String? beanJson,
    $core.String? nodeId,
    ProfileTest? test,
    $fixnum.Int64? up,
    $fixnum.Int64? down,
  }) {
    final result = Profile._();
    if (id != null) result.id = id;
    if (groupId != null) result.groupId = groupId;
    if (order != null) result.order = order;
    if (type != null) result.type = type;
    if (name != null) result.name = name;
    if (address != null) result.address = address;
    if (beanJson != null) result.beanJson = beanJson;
    if (nodeId != null) result.nodeId = nodeId;
    if (test != null) result.test = test;
    if (up != null) result.up = up;
    if (down != null) result.down = down;
    return result;
  }

  Profile._();

  factory Profile.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Profile()..mergeFromBuffer(data, registry);
  factory Profile.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Profile()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Profile',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Profile.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'order')
    ..aOS(4, _omitFieldNames ? '' : 'type')
    ..aOS(5, _omitFieldNames ? '' : 'name')
    ..aOS(6, _omitFieldNames ? '' : 'address')
    ..aOS(7, _omitFieldNames ? '' : 'beanJson')
    ..aOS(9, _omitFieldNames ? '' : 'nodeId')
    ..aOM<ProfileTest>(10, _omitFieldNames ? '' : 'test',
        subBuilder: ProfileTest.$_createMessage)
    ..aInt64(11, _omitFieldNames ? '' : 'up')
    ..aInt64(12, _omitFieldNames ? '' : 'down')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Profile clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Profile copyWith(void Function(Profile) updates) =>
      super.copyWith((message) => updates(message as Profile)) as Profile;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Profile() / Profile.new instead')
  static Profile create() => Profile._();
  static $pb.GeneratedMessage $_createMessage() => Profile._();
  @$core.override
  Profile createEmptyInstance() => Profile._();
  @$core.pragma('dart2js:noInline')
  static Profile getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Profile>(Profile.$_createMessage);
  static Profile? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get groupId => $_getI64(1);
  @$pb.TagNumber(2)
  set groupId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get order => $_getI64(2);
  @$pb.TagNumber(3)
  set order($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOrder() => $_has(2);
  @$pb.TagNumber(3)
  void clearOrder() => $_clearField(3);

  /// the bean's type, as the app's TypeMap names it: naive, hysteria, vmess (VLESS too), socks... Beside them (24)
  /// shadowtls, and chain: its bean's proxies are profiles' ids, the one this computer dials first, the one the traffic
  /// leaves from last. Two at the least, each there and once (INVALID_ARGUMENT); a chain with one deleted since does not
  /// connect (FAILED_PRECONDITION). No link shares either
  @$pb.TagNumber(4)
  $core.String get type => $_getSZ(3);
  @$pb.TagNumber(4)
  set type($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasType() => $_has(3);
  @$pb.TagNumber(4)
  void clearType() => $_clearField(4);

  /// the bean's display name and address; not saved, the bean's own are
  @$pb.TagNumber(5)
  $core.String get name => $_getSZ(4);
  @$pb.TagNumber(5)
  set name($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasName() => $_has(4);
  @$pb.TagNumber(5)
  void clearName() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get address => $_getSZ(5);
  @$pb.TagNumber(6)
  set address($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAddress() => $_has(5);
  @$pb.TagNumber(6)
  void clearAddress() => $_clearField(6);

  /// the whole bean: JSON with the app's field names, as the golden fixtures have it; empty in a list's rows
  @$pb.TagNumber(7)
  $core.String get beanJson => $_getSZ(6);
  @$pb.TagNumber(7)
  set beanJson($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasBeanJson() => $_has(6);
  @$pb.TagNumber(7)
  void clearBeanJson() => $_clearField(7);

  /// the raycontrol node whose subscription's profile this is; "" for none
  @$pb.TagNumber(9)
  $core.String get nodeId => $_getSZ(7);
  @$pb.TagNumber(9)
  set nodeId($core.String value) => $_setString(7, value);
  @$pb.TagNumber(9)
  $core.bool hasNodeId() => $_has(7);
  @$pb.TagNumber(9)
  void clearNodeId() => $_clearField(9);

  /// its last test (TestProfiles); none: never tested, or not since it came back
  @$pb.TagNumber(10)
  ProfileTest get test => $_getN(8);
  @$pb.TagNumber(10)
  set test(ProfileTest value) => $_setField(10, value);
  @$pb.TagNumber(10)
  $core.bool hasTest() => $_has(8);
  @$pb.TagNumber(10)
  void clearTest() => $_clearField(10);
  @$pb.TagNumber(10)
  ProfileTest ensureTest() => $_ensure(8);

  /// the bytes that went through the core to its outbound and back since it is here, until ClearTraffic: as the core
  /// hands them over, without the protocol's own. In a group's choice each profile has its own (22)
  @$pb.TagNumber(11)
  $fixnum.Int64 get up => $_getI64(9);
  @$pb.TagNumber(11)
  set up($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(11)
  $core.bool hasUp() => $_has(9);
  @$pb.TagNumber(11)
  void clearUp() => $_clearField(11);

  @$pb.TagNumber(12)
  $fixnum.Int64 get down => $_getI64(10);
  @$pb.TagNumber(12)
  set down($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(12)
  $core.bool hasDown() => $_has(10);
  @$pb.TagNumber(12)
  void clearDown() => $_clearField(12);
}

class TestRequest extends $pb.GeneratedMessage {
  factory TestRequest({
    TestRequest_Mode? mode,
    $fixnum.Int64? groupId,
    $core.Iterable<$fixnum.Int64>? ids,
  }) {
    final result = TestRequest._();
    if (mode != null) result.mode = mode;
    if (groupId != null) result.groupId = groupId;
    if (ids != null) result.ids.addAll(ids);
    return result;
  }

  TestRequest._();

  factory TestRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TestRequest()..mergeFromBuffer(data, registry);
  factory TestRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TestRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TestRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: TestRequest.$_createMessage)
    ..aE<TestRequest_Mode>(1, _omitFieldNames ? '' : 'mode',
        enumValues: TestRequest_Mode.values)
    ..aInt64(2, _omitFieldNames ? '' : 'groupId')
    ..p<$fixnum.Int64>(3, _omitFieldNames ? '' : 'ids', $pb.PbFieldType.K6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TestRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TestRequest copyWith(void Function(TestRequest) updates) =>
      super.copyWith((message) => updates(message as TestRequest))
          as TestRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TestRequest() / TestRequest.new instead')
  static TestRequest create() => TestRequest._();
  static $pb.GeneratedMessage $_createMessage() => TestRequest._();
  @$core.override
  TestRequest createEmptyInstance() => TestRequest._();
  @$core.pragma('dart2js:noInline')
  static TestRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TestRequest>(
          TestRequest.$_createMessage);
  static TestRequest? _defaultInstance;

  @$pb.TagNumber(1)
  TestRequest_Mode get mode => $_getN(0);
  @$pb.TagNumber(1)
  set mode(TestRequest_Mode value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasMode() => $_has(0);
  @$pb.TagNumber(1)
  void clearMode() => $_clearField(1);

  /// the group's profiles; 0 with no ids: every group's
  @$pb.TagNumber(2)
  $fixnum.Int64 get groupId => $_getI64(1);
  @$pb.TagNumber(2)
  set groupId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  /// these profiles in place of a group's; those that are not there are left out
  @$pb.TagNumber(3)
  $pb.PbList<$fixnum.Int64> get ids => $_getList(2);
}

/// A profile's test (the app's ProxyEntity ping, status and error).
class ProfileTest extends $pb.GeneratedMessage {
  factory ProfileTest({
    $fixnum.Int64? id,
    ProfileTest_Status? status,
    $core.int? pingMs,
    $core.String? error,
    TestRequest_Mode? mode,
  }) {
    final result = ProfileTest._();
    if (id != null) result.id = id;
    if (status != null) result.status = status;
    if (pingMs != null) result.pingMs = pingMs;
    if (error != null) result.error = error;
    if (mode != null) result.mode = mode;
    return result;
  }

  ProfileTest._();

  factory ProfileTest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileTest()..mergeFromBuffer(data, registry);
  factory ProfileTest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileTest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProfileTest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ProfileTest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aE<ProfileTest_Status>(2, _omitFieldNames ? '' : 'status',
        enumValues: ProfileTest_Status.values)
    ..aI(3, _omitFieldNames ? '' : 'pingMs')
    ..aOS(4, _omitFieldNames ? '' : 'error')
    ..aE<TestRequest_Mode>(5, _omitFieldNames ? '' : 'mode',
        enumValues: TestRequest_Mode.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileTest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileTest copyWith(void Function(ProfileTest) updates) =>
      super.copyWith((message) => updates(message as ProfileTest))
          as ProfileTest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProfileTest() / ProfileTest.new instead')
  static ProfileTest create() => ProfileTest._();
  static $pb.GeneratedMessage $_createMessage() => ProfileTest._();
  @$core.override
  ProfileTest createEmptyInstance() => ProfileTest._();
  @$core.pragma('dart2js:noInline')
  static ProfileTest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ProfileTest>(
          ProfileTest.$_createMessage);
  static ProfileTest? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  ProfileTest_Status get status => $_getN(1);
  @$pb.TagNumber(2)
  set status(ProfileTest_Status value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatus() => $_clearField(2);

  /// the time, ms, with AVAILABLE: of the connection (TCP_PING), of the request's answer (URL_TEST)
  @$pb.TagNumber(3)
  $core.int get pingMs => $_getIZ(2);
  @$pb.TagNumber(3)
  set pingMs($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPingMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearPingMs() => $_clearField(3);

  /// why, with UNREACHABLE and FAILED: "timeout", "refused", "unreachable", "domain not found", or the error's words
  @$pb.TagNumber(4)
  $core.String get error => $_getSZ(3);
  @$pb.TagNumber(4)
  set error($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasError() => $_has(3);
  @$pb.TagNumber(4)
  void clearError() => $_clearField(4);

  @$pb.TagNumber(5)
  TestRequest_Mode get mode => $_getN(4);
  @$pb.TagNumber(5)
  set mode(TestRequest_Mode value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasMode() => $_has(4);
  @$pb.TagNumber(5)
  void clearMode() => $_clearField(5);
}

class ProfileList extends $pb.GeneratedMessage {
  factory ProfileList({
    $core.Iterable<Profile>? profiles,
  }) {
    final result = ProfileList._();
    if (profiles != null) result.profiles.addAll(profiles);
    return result;
  }

  ProfileList._();

  factory ProfileList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileList()..mergeFromBuffer(data, registry);
  factory ProfileList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileList()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProfileList',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ProfileList.$_createMessage)
    ..pPM<Profile>(1, _omitFieldNames ? '' : 'profiles',
        subBuilder: Profile.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileList copyWith(void Function(ProfileList) updates) =>
      super.copyWith((message) => updates(message as ProfileList))
          as ProfileList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProfileList() / ProfileList.new instead')
  static ProfileList create() => ProfileList._();
  static $pb.GeneratedMessage $_createMessage() => ProfileList._();
  @$core.override
  ProfileList createEmptyInstance() => ProfileList._();
  @$core.pragma('dart2js:noInline')
  static ProfileList getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ProfileList>(
          ProfileList.$_createMessage);
  static ProfileList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Profile> get profiles => $_getList(0);
}

class ProfileId extends $pb.GeneratedMessage {
  factory ProfileId({
    $fixnum.Int64? id,
  }) {
    final result = ProfileId._();
    if (id != null) result.id = id;
    return result;
  }

  ProfileId._();

  factory ProfileId.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileId()..mergeFromBuffer(data, registry);
  factory ProfileId.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileId()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProfileId',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ProfileId.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileId clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileId copyWith(void Function(ProfileId) updates) =>
      super.copyWith((message) => updates(message as ProfileId)) as ProfileId;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProfileId() / ProfileId.new instead')
  static ProfileId create() => ProfileId._();
  static $pb.GeneratedMessage $_createMessage() => ProfileId._();
  @$core.override
  ProfileId createEmptyInstance() => ProfileId._();
  @$core.pragma('dart2js:noInline')
  static ProfileId getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ProfileId>(ProfileId.$_createMessage);
  static ProfileId? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class ShareLink extends $pb.GeneratedMessage {
  factory ShareLink({
    $core.String? link,
  }) {
    final result = ShareLink._();
    if (link != null) result.link = link;
    return result;
  }

  ShareLink._();

  factory ShareLink.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ShareLink()..mergeFromBuffer(data, registry);
  factory ShareLink.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ShareLink()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ShareLink',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ShareLink.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'link')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ShareLink clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ShareLink copyWith(void Function(ShareLink) updates) =>
      super.copyWith((message) => updates(message as ShareLink)) as ShareLink;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ShareLink() / ShareLink.new instead')
  static ShareLink create() => ShareLink._();
  static $pb.GeneratedMessage $_createMessage() => ShareLink._();
  @$core.override
  ShareLink createEmptyInstance() => ShareLink._();
  @$core.pragma('dart2js:noInline')
  static ShareLink getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ShareLink>(ShareLink.$_createMessage);
  static ShareLink? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get link => $_getSZ(0);
  @$pb.TagNumber(1)
  set link($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLink() => $_has(0);
  @$pb.TagNumber(1)
  void clearLink() => $_clearField(1);
}

class ExportedConfig extends $pb.GeneratedMessage {
  factory ExportedConfig({
    $core.String? config,
  }) {
    final result = ExportedConfig._();
    if (config != null) result.config = config;
    return result;
  }

  ExportedConfig._();

  factory ExportedConfig.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExportedConfig()..mergeFromBuffer(data, registry);
  factory ExportedConfig.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExportedConfig()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExportedConfig',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ExportedConfig.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'config')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportedConfig clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportedConfig copyWith(void Function(ExportedConfig) updates) =>
      super.copyWith((message) => updates(message as ExportedConfig))
          as ExportedConfig;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExportedConfig() / ExportedConfig.new instead')
  static ExportedConfig create() => ExportedConfig._();
  static $pb.GeneratedMessage $_createMessage() => ExportedConfig._();
  @$core.override
  ExportedConfig createEmptyInstance() => ExportedConfig._();
  @$core.pragma('dart2js:noInline')
  static ExportedConfig getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExportedConfig>(
          ExportedConfig.$_createMessage);
  static ExportedConfig? _defaultInstance;

  /// JSON, indented
  @$pb.TagNumber(1)
  $core.String get config => $_getSZ(0);
  @$pb.TagNumber(1)
  set config($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConfig() => $_has(0);
  @$pb.TagNumber(1)
  void clearConfig() => $_clearField(1);
}

class ConnectRequest extends $pb.GeneratedMessage {
  factory ConnectRequest({
    $fixnum.Int64? profileId,
    ConnectRequest_Mode? mode,
  }) {
    final result = ConnectRequest._();
    if (profileId != null) result.profileId = profileId;
    if (mode != null) result.mode = mode;
    return result;
  }

  ConnectRequest._();

  factory ConnectRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConnectRequest()..mergeFromBuffer(data, registry);
  factory ConnectRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConnectRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConnectRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ConnectRequest.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'profileId')
    ..aE<ConnectRequest_Mode>(2, _omitFieldNames ? '' : 'mode',
        enumValues: ConnectRequest_Mode.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConnectRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConnectRequest copyWith(void Function(ConnectRequest) updates) =>
      super.copyWith((message) => updates(message as ConnectRequest))
          as ConnectRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConnectRequest() / ConnectRequest.new instead')
  static ConnectRequest create() => ConnectRequest._();
  static $pb.GeneratedMessage $_createMessage() => ConnectRequest._();
  @$core.override
  ConnectRequest createEmptyInstance() => ConnectRequest._();
  @$core.pragma('dart2js:noInline')
  static ConnectRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConnectRequest>(
          ConnectRequest.$_createMessage);
  static ConnectRequest? _defaultInstance;

  /// the profile; 0: the selected one
  @$pb.TagNumber(1)
  $fixnum.Int64 get profileId => $_getI64(0);
  @$pb.TagNumber(1)
  set profileId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasProfileId() => $_has(0);
  @$pb.TagNumber(1)
  void clearProfileId() => $_clearField(1);

  /// none: the settings' (service_mode)
  @$pb.TagNumber(2)
  ConnectRequest_Mode get mode => $_getN(1);
  @$pb.TagNumber(2)
  set mode(ConnectRequest_Mode value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasMode() => $_has(1);
  @$pb.TagNumber(2)
  void clearMode() => $_clearField(2);
}

/// A computer's settings: those its config's build takes (nikoconf.Settings, the app's ConfigSettings), with the app's
/// values; as JSON their names are the app's (mixedPort). The window's own (its view) are the window's.
class Settings extends $pb.GeneratedMessage {
  factory Settings({
    $core.String? serviceMode,
    $core.bool? systemProxy,
    $core.int? tunImplementation,
    $core.int? mtu,
    $core.int? ipv6Mode,
    $core.bool? globalAllowInsecure,
    $core.String? remoteDns,
    $core.String? directDns,
    $core.bool? enableFakeDns,
    $core.String? domainStrategyForRemote,
    $core.String? domainStrategyForDirect,
    $core.String? domainStrategyForServer,
    $core.bool? dnsOptimisticCache,
    $core.bool? bypassLanInCore,
    $core.int? mixedPort,
    $core.String? mixedUsername,
    $core.String? mixedPassword,
    $core.bool? allowAccess,
    $core.int? trafficSniffing,
    $core.bool? resolveDestination,
    $core.bool? refuseQuicOverStreams,
    $core.bool? icmpNoLocalReply,
    $core.int? logLevel,
    $core.int? programsMode,
    $core.String? programs,
    $core.bool? enableDnsRouting,
    $core.int? ruleSetUpdateHours,
    $core.int? dpiDirect,
    $core.String? dpiDirectPreset,
    $core.String? dpiDirectCustom,
    $core.bool? icmpThroughNode,
    $core.String? forwards,
    $core.String? connectionTestUrl,
    $core.bool? honestConnect,
    $core.String? raycontrolDnsttResolver,
    $core.String? raycontrolMasterDnsResolvers,
    $core.bool? raycontrolAutoSwitch,
    $core.bool? profileTrafficStatistics,
    $core.String? lanInboundPorts,
    $core.bool? yggdrasilEnabled,
    $core.String? yggdrasilPeers,
    $core.bool? yggdrasilPeersViaProxy,
    $core.bool? yggdrasilTlsChrome,
    $core.String? yggdrasilInboundPorts,
    $core.String? yggdrasilAddress,
    $core.bool? lanDirect,
  }) {
    final result = Settings._();
    if (serviceMode != null) result.serviceMode = serviceMode;
    if (systemProxy != null) result.systemProxy = systemProxy;
    if (tunImplementation != null) result.tunImplementation = tunImplementation;
    if (mtu != null) result.mtu = mtu;
    if (ipv6Mode != null) result.ipv6Mode = ipv6Mode;
    if (globalAllowInsecure != null)
      result.globalAllowInsecure = globalAllowInsecure;
    if (remoteDns != null) result.remoteDns = remoteDns;
    if (directDns != null) result.directDns = directDns;
    if (enableFakeDns != null) result.enableFakeDns = enableFakeDns;
    if (domainStrategyForRemote != null)
      result.domainStrategyForRemote = domainStrategyForRemote;
    if (domainStrategyForDirect != null)
      result.domainStrategyForDirect = domainStrategyForDirect;
    if (domainStrategyForServer != null)
      result.domainStrategyForServer = domainStrategyForServer;
    if (dnsOptimisticCache != null)
      result.dnsOptimisticCache = dnsOptimisticCache;
    if (bypassLanInCore != null) result.bypassLanInCore = bypassLanInCore;
    if (mixedPort != null) result.mixedPort = mixedPort;
    if (mixedUsername != null) result.mixedUsername = mixedUsername;
    if (mixedPassword != null) result.mixedPassword = mixedPassword;
    if (allowAccess != null) result.allowAccess = allowAccess;
    if (trafficSniffing != null) result.trafficSniffing = trafficSniffing;
    if (resolveDestination != null)
      result.resolveDestination = resolveDestination;
    if (refuseQuicOverStreams != null)
      result.refuseQuicOverStreams = refuseQuicOverStreams;
    if (icmpNoLocalReply != null) result.icmpNoLocalReply = icmpNoLocalReply;
    if (logLevel != null) result.logLevel = logLevel;
    if (programsMode != null) result.programsMode = programsMode;
    if (programs != null) result.programs = programs;
    if (enableDnsRouting != null) result.enableDnsRouting = enableDnsRouting;
    if (ruleSetUpdateHours != null)
      result.ruleSetUpdateHours = ruleSetUpdateHours;
    if (dpiDirect != null) result.dpiDirect = dpiDirect;
    if (dpiDirectPreset != null) result.dpiDirectPreset = dpiDirectPreset;
    if (dpiDirectCustom != null) result.dpiDirectCustom = dpiDirectCustom;
    if (icmpThroughNode != null) result.icmpThroughNode = icmpThroughNode;
    if (forwards != null) result.forwards = forwards;
    if (connectionTestUrl != null) result.connectionTestUrl = connectionTestUrl;
    if (honestConnect != null) result.honestConnect = honestConnect;
    if (raycontrolDnsttResolver != null)
      result.raycontrolDnsttResolver = raycontrolDnsttResolver;
    if (raycontrolMasterDnsResolvers != null)
      result.raycontrolMasterDnsResolvers = raycontrolMasterDnsResolvers;
    if (raycontrolAutoSwitch != null)
      result.raycontrolAutoSwitch = raycontrolAutoSwitch;
    if (profileTrafficStatistics != null)
      result.profileTrafficStatistics = profileTrafficStatistics;
    if (lanInboundPorts != null) result.lanInboundPorts = lanInboundPorts;
    if (yggdrasilEnabled != null) result.yggdrasilEnabled = yggdrasilEnabled;
    if (yggdrasilPeers != null) result.yggdrasilPeers = yggdrasilPeers;
    if (yggdrasilPeersViaProxy != null)
      result.yggdrasilPeersViaProxy = yggdrasilPeersViaProxy;
    if (yggdrasilTlsChrome != null)
      result.yggdrasilTlsChrome = yggdrasilTlsChrome;
    if (yggdrasilInboundPorts != null)
      result.yggdrasilInboundPorts = yggdrasilInboundPorts;
    if (yggdrasilAddress != null) result.yggdrasilAddress = yggdrasilAddress;
    if (lanDirect != null) result.lanDirect = lanDirect;
    return result;
  }

  Settings._();

  factory Settings.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Settings()..mergeFromBuffer(data, registry);
  factory Settings.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Settings()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Settings',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Settings.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'serviceMode')
    ..aOB(2, _omitFieldNames ? '' : 'systemProxy')
    ..aI(3, _omitFieldNames ? '' : 'tunImplementation')
    ..aI(4, _omitFieldNames ? '' : 'mtu')
    ..aI(5, _omitFieldNames ? '' : 'ipv6Mode')
    ..aOB(6, _omitFieldNames ? '' : 'globalAllowInsecure')
    ..aOS(7, _omitFieldNames ? '' : 'remoteDns')
    ..aOS(8, _omitFieldNames ? '' : 'directDns')
    ..aOB(9, _omitFieldNames ? '' : 'enableFakeDns')
    ..aOS(10, _omitFieldNames ? '' : 'domainStrategyForRemote')
    ..aOS(11, _omitFieldNames ? '' : 'domainStrategyForDirect')
    ..aOS(12, _omitFieldNames ? '' : 'domainStrategyForServer')
    ..aOB(13, _omitFieldNames ? '' : 'dnsOptimisticCache')
    ..aOB(14, _omitFieldNames ? '' : 'bypassLanInCore')
    ..aI(15, _omitFieldNames ? '' : 'mixedPort')
    ..aOS(16, _omitFieldNames ? '' : 'mixedUsername')
    ..aOS(17, _omitFieldNames ? '' : 'mixedPassword')
    ..aOB(18, _omitFieldNames ? '' : 'allowAccess')
    ..aI(19, _omitFieldNames ? '' : 'trafficSniffing')
    ..aOB(20, _omitFieldNames ? '' : 'resolveDestination')
    ..aOB(21, _omitFieldNames ? '' : 'refuseQuicOverStreams')
    ..aOB(22, _omitFieldNames ? '' : 'icmpNoLocalReply')
    ..aI(23, _omitFieldNames ? '' : 'logLevel')
    ..aI(24, _omitFieldNames ? '' : 'programsMode')
    ..aOS(25, _omitFieldNames ? '' : 'programs')
    ..aOB(26, _omitFieldNames ? '' : 'enableDnsRouting')
    ..aI(27, _omitFieldNames ? '' : 'ruleSetUpdateHours')
    ..aI(28, _omitFieldNames ? '' : 'dpiDirect')
    ..aOS(29, _omitFieldNames ? '' : 'dpiDirectPreset')
    ..aOS(30, _omitFieldNames ? '' : 'dpiDirectCustom')
    ..aOB(31, _omitFieldNames ? '' : 'icmpThroughNode')
    ..aOS(32, _omitFieldNames ? '' : 'forwards')
    ..aOS(33, _omitFieldNames ? '' : 'connectionTestURL',
        protoName: 'connection_test_url')
    ..aOB(34, _omitFieldNames ? '' : 'honestConnect')
    ..aOS(35, _omitFieldNames ? '' : 'raycontrolDnsttResolver')
    ..aOS(36, _omitFieldNames ? '' : 'raycontrolMasterDnsResolvers')
    ..aOB(37, _omitFieldNames ? '' : 'raycontrolAutoSwitch')
    ..aOB(38, _omitFieldNames ? '' : 'profileTrafficStatistics')
    ..aOS(39, _omitFieldNames ? '' : 'lanInboundPorts')
    ..aOB(40, _omitFieldNames ? '' : 'yggdrasilEnabled')
    ..aOS(41, _omitFieldNames ? '' : 'yggdrasilPeers')
    ..aOB(42, _omitFieldNames ? '' : 'yggdrasilPeersViaProxy')
    ..aOB(43, _omitFieldNames ? '' : 'yggdrasilTlsChrome')
    ..aOS(44, _omitFieldNames ? '' : 'yggdrasilInboundPorts')
    ..aOS(45, _omitFieldNames ? '' : 'yggdrasilAddress')
    ..aOB(46, _omitFieldNames ? '' : 'lanDirect')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Settings clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Settings copyWith(void Function(Settings) updates) =>
      super.copyWith((message) => updates(message as Settings)) as Settings;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Settings() / Settings.new instead')
  static Settings create() => Settings._();
  static $pb.GeneratedMessage $_createMessage() => Settings._();
  @$core.override
  Settings createEmptyInstance() => Settings._();
  @$core.pragma('dart2js:noInline')
  static Settings getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Settings>(Settings.$_createMessage);
  static Settings? _defaultInstance;

  /// proxy or vpn: how the computer's traffic reaches the core (D-NAV-02) where Connect asks no mode; proxy by default
  @$pb.TagNumber(1)
  $core.String get serviceMode => $_getSZ(0);
  @$pb.TagNumber(1)
  set serviceMode($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasServiceMode() => $_has(0);
  @$pb.TagNumber(1)
  void clearServiceMode() => $_clearField(1);

  /// in proxy mode the local proxy is the system's while the core runs: the daemon sets it for the user who connected,
  /// and ManagedService.SetSystemProxyEnabled turns it off and on; on by default on Windows
  @$pb.TagNumber(2)
  $core.bool get systemProxy => $_getBF(1);
  @$pb.TagNumber(2)
  set systemProxy($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSystemProxy() => $_has(1);
  @$pb.TagNumber(2)
  void clearSystemProxy() => $_clearField(2);

  /// the TUN's stack: 0 gVisor, 1 system, 2 mixed
  @$pb.TagNumber(3)
  $core.int get tunImplementation => $_getIZ(2);
  @$pb.TagNumber(3)
  set tunImplementation($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTunImplementation() => $_has(2);
  @$pb.TagNumber(3)
  void clearTunImplementation() => $_clearField(3);

  /// the TUN's, from 1000 to 10000
  @$pb.TagNumber(4)
  $core.int get mtu => $_getIZ(3);
  @$pb.TagNumber(4)
  set mtu($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasMtu() => $_has(3);
  @$pb.TagNumber(4)
  void clearMtu() => $_clearField(4);

  /// 0 off, 1 on, 2 first, 3 only
  @$pb.TagNumber(5)
  $core.int get ipv6Mode => $_getIZ(4);
  @$pb.TagNumber(5)
  set ipv6Mode($core.int value) => $_setSignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasIpv6Mode() => $_has(4);
  @$pb.TagNumber(5)
  void clearIpv6Mode() => $_clearField(5);

  /// no profile checks its server's certificate
  @$pb.TagNumber(6)
  $core.bool get globalAllowInsecure => $_getBF(5);
  @$pb.TagNumber(6)
  set globalAllowInsecure($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasGlobalAllowInsecure() => $_has(5);
  @$pb.TagNumber(6)
  void clearGlobalAllowInsecure() => $_clearField(6);

  /// DNS servers, a line each, "#" a comment, as the app reads them: the build takes the first (D-SET-18). "local"
  /// is the system's
  @$pb.TagNumber(7)
  $core.String get remoteDns => $_getSZ(6);
  @$pb.TagNumber(7)
  set remoteDns($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRemoteDns() => $_has(6);
  @$pb.TagNumber(7)
  void clearRemoteDns() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get directDns => $_getSZ(7);
  @$pb.TagNumber(8)
  set directDns($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasDirectDns() => $_has(7);
  @$pb.TagNumber(8)
  void clearDirectDns() => $_clearField(8);

  /// fake addresses for the TUN's queries
  @$pb.TagNumber(9)
  $core.bool get enableFakeDns => $_getBF(8);
  @$pb.TagNumber(9)
  set enableFakeDns($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasEnableFakeDns() => $_has(8);
  @$pb.TagNumber(9)
  void clearEnableFakeDns() => $_clearField(9);

  /// "" for the core's own, else auto, prefer_ipv4, prefer_ipv6, ipv4_only or ipv6_only
  @$pb.TagNumber(10)
  $core.String get domainStrategyForRemote => $_getSZ(9);
  @$pb.TagNumber(10)
  set domainStrategyForRemote($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasDomainStrategyForRemote() => $_has(9);
  @$pb.TagNumber(10)
  void clearDomainStrategyForRemote() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get domainStrategyForDirect => $_getSZ(10);
  @$pb.TagNumber(11)
  set domainStrategyForDirect($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasDomainStrategyForDirect() => $_has(10);
  @$pb.TagNumber(11)
  void clearDomainStrategyForDirect() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get domainStrategyForServer => $_getSZ(11);
  @$pb.TagNumber(12)
  set domainStrategyForServer($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasDomainStrategyForServer() => $_has(11);
  @$pb.TagNumber(12)
  void clearDomainStrategyForServer() => $_clearField(12);

  /// an expired cache entry answered at once and refreshed behind
  @$pb.TagNumber(13)
  $core.bool get dnsOptimisticCache => $_getBF(12);
  @$pb.TagNumber(13)
  set dnsOptimisticCache($core.bool value) => $_setBool(12, value);
  @$pb.TagNumber(13)
  $core.bool hasDnsOptimisticCache() => $_has(12);
  @$pb.TagNumber(13)
  void clearDnsOptimisticCache() => $_clearField(13);

  /// private addresses go direct (D-SET-16)
  @$pb.TagNumber(14)
  $core.bool get bypassLanInCore => $_getBF(13);
  @$pb.TagNumber(14)
  set bypassLanInCore($core.bool value) => $_setBool(13, value);
  @$pb.TagNumber(14)
  $core.bool hasBypassLanInCore() => $_has(13);
  @$pb.TagNumber(14)
  void clearBypassLanInCore() => $_clearField(14);

  /// the local proxy: its port, from 1 to 65535
  @$pb.TagNumber(15)
  $core.int get mixedPort => $_getIZ(14);
  @$pb.TagNumber(15)
  set mixedPort($core.int value) => $_setSignedInt32(14, value);
  @$pb.TagNumber(15)
  $core.bool hasMixedPort() => $_has(14);
  @$pb.TagNumber(15)
  void clearMixedPort() => $_clearField(15);

  /// its login, none where the password is empty: the user's name (no colon; empty: "user") and password, printable
  /// characters, 255 bytes at most
  @$pb.TagNumber(16)
  $core.String get mixedUsername => $_getSZ(15);
  @$pb.TagNumber(16)
  set mixedUsername($core.String value) => $_setString(15, value);
  @$pb.TagNumber(16)
  $core.bool hasMixedUsername() => $_has(15);
  @$pb.TagNumber(16)
  void clearMixedUsername() => $_clearField(16);

  @$pb.TagNumber(17)
  $core.String get mixedPassword => $_getSZ(16);
  @$pb.TagNumber(17)
  set mixedPassword($core.String value) => $_setString(16, value);
  @$pb.TagNumber(17)
  $core.bool hasMixedPassword() => $_has(16);
  @$pb.TagNumber(17)
  void clearMixedPassword() => $_clearField(17);

  /// it listens on every address, not 127.0.0.1 alone: other devices of the LAN may use it
  @$pb.TagNumber(18)
  $core.bool get allowAccess => $_getBF(17);
  @$pb.TagNumber(18)
  set allowAccess($core.bool value) => $_setBool(17, value);
  @$pb.TagNumber(18)
  $core.bool hasAllowAccess() => $_has(17);
  @$pb.TagNumber(18)
  void clearAllowAccess() => $_clearField(18);

  /// 0 off, 1 on
  @$pb.TagNumber(19)
  $core.int get trafficSniffing => $_getIZ(18);
  @$pb.TagNumber(19)
  set trafficSniffing($core.int value) => $_setSignedInt32(18, value);
  @$pb.TagNumber(19)
  $core.bool hasTrafficSniffing() => $_has(18);
  @$pb.TagNumber(19)
  void clearTrafficSniffing() => $_clearField(19);

  /// domains resolved before routing
  @$pb.TagNumber(20)
  $core.bool get resolveDestination => $_getBF(19);
  @$pb.TagNumber(20)
  set resolveDestination($core.bool value) => $_setBool(19, value);
  @$pb.TagNumber(20)
  $core.bool hasResolveDestination() => $_has(19);
  @$pb.TagNumber(20)
  void clearResolveDestination() => $_clearField(20);

  /// QUIC refused on a profile that carries UDP inside a stream, so browsers go to TCP at once
  @$pb.TagNumber(21)
  $core.bool get refuseQuicOverStreams => $_getBF(20);
  @$pb.TagNumber(21)
  set refuseQuicOverStreams($core.bool value) => $_setBool(20, value);
  @$pb.TagNumber(21)
  $core.bool hasRefuseQuicOverStreams() => $_has(20);
  @$pb.TagNumber(21)
  void clearRefuseQuicOverStreams() => $_clearField(21);

  /// an echo no outbound carries refused, not answered by the TUN
  @$pb.TagNumber(22)
  $core.bool get icmpNoLocalReply => $_getBF(21);
  @$pb.TagNumber(22)
  set icmpNoLocalReply($core.bool value) => $_setBool(21, value);
  @$pb.TagNumber(22)
  $core.bool hasIcmpNoLocalReply() => $_has(21);
  @$pb.TagNumber(22)
  void clearIcmpNoLocalReply() => $_clearField(22);

  /// the core's log: 0 none (panic alone), 1 warn, 2 info, 3 debug, 4 trace
  @$pb.TagNumber(23)
  $core.int get logLevel => $_getIZ(22);
  @$pb.TagNumber(23)
  set logLevel($core.int value) => $_setSignedInt32(22, value);
  @$pb.TagNumber(23)
  $core.bool hasLogLevel() => $_has(22);
  @$pb.TagNumber(23)
  void clearLogLevel() => $_clearField(23);

  /// which programs go through Niko (D-RULES-06), as the phone's per-app proxy: 0 all, 1 only those of programs (the
  /// rest direct), 2 all but those; a rule by program ahead of the rules
  @$pb.TagNumber(24)
  $core.int get programsMode => $_getIZ(23);
  @$pb.TagNumber(24)
  set programsMode($core.int value) => $_setSignedInt32(23, value);
  @$pb.TagNumber(24)
  $core.bool hasProgramsMode() => $_has(23);
  @$pb.TagNumber(24)
  void clearProgramsMode() => $_clearField(24);

  /// the programs, a line each: a name ("firefox.exe") or a full path, as the system names the process; empty lines
  /// are none
  @$pb.TagNumber(25)
  $core.String get programs => $_getSZ(24);
  @$pb.TagNumber(25)
  set programs($core.String value) => $_setString(24, value);
  @$pb.TagNumber(25)
  $core.bool hasPrograms() => $_has(24);
  @$pb.TagNumber(25)
  void clearPrograms() => $_clearField(25);

  /// the rules' DNS rules: a rule's domains looked up by its way's DNS (direct ones by the direct DNS)
  @$pb.TagNumber(26)
  $core.bool get enableDnsRouting => $_getBF(25);
  @$pb.TagNumber(26)
  set enableDnsRouting($core.bool value) => $_setBool(25, value);
  @$pb.TagNumber(26)
  $core.bool hasEnableDnsRouting() => $_has(25);
  @$pb.TagNumber(26)
  void clearEnableDnsRouting() => $_clearField(26);

  /// how often the rule-sets are fetched again, in hours: from 1 to 720
  @$pb.TagNumber(27)
  $core.int get ruleSetUpdateHours => $_getIZ(26);
  @$pb.TagNumber(27)
  set ruleSetUpdateHours($core.int value) => $_setSignedInt32(26, value);
  @$pb.TagNumber(27)
  $core.bool hasRuleSetUpdateHours() => $_has(26);
  @$pb.TagNumber(27)
  void clearRuleSetUpdateHours() => $_clearField(27);

  /// «Обход DPI для прямых соединений» on the direct rules with their dpi_bypass: 0 off, 1 a ready-made strategy
  /// (dpi_direct_preset: tlsrec_sni, split_sni, disoob_sld, disorder_1), 2 a ByeDPI string (dpi_direct_custom)
  @$pb.TagNumber(28)
  $core.int get dpiDirect => $_getIZ(27);
  @$pb.TagNumber(28)
  set dpiDirect($core.int value) => $_setSignedInt32(27, value);
  @$pb.TagNumber(28)
  $core.bool hasDpiDirect() => $_has(27);
  @$pb.TagNumber(28)
  void clearDpiDirect() => $_clearField(28);

  @$pb.TagNumber(29)
  $core.String get dpiDirectPreset => $_getSZ(28);
  @$pb.TagNumber(29)
  set dpiDirectPreset($core.String value) => $_setString(28, value);
  @$pb.TagNumber(29)
  $core.bool hasDpiDirectPreset() => $_has(28);
  @$pb.TagNumber(29)
  void clearDpiDirectPreset() => $_clearField(29);

  @$pb.TagNumber(30)
  $core.String get dpiDirectCustom => $_getSZ(29);
  @$pb.TagNumber(30)
  set dpiDirectCustom($core.String value) => $_setString(29, value);
  @$pb.TagNumber(30)
  $core.bool hasDpiDirectCustom() => $_has(29);
  @$pb.TagNumber(30)
  void clearDpiDirectCustom() => $_clearField(30);

  /// ping and traceroute through the node (D-SET-28, raycontrol icmp-v1) where the profile's link says the node has
  /// them (icmp=1): in VPN mode the TUN's echo requests go to the node, which pings for the app, where the TUN would
  /// answer them itself. Off by default, as the app's. Ping needs it in VPN mode alone
  @$pb.TagNumber(31)
  $core.bool get icmpThroughNode => $_getBF(30);
  @$pb.TagNumber(31)
  set icmpThroughNode($core.bool value) => $_setBool(30, value);
  @$pb.TagNumber(31)
  $core.bool hasIcmpThroughNode() => $_has(30);
  @$pb.TagNumber(31)
  void clearIcmpThroughNode() => $_clearField(31);

  /// local forwards, a line each: tcp|udp|both:PORT=HOST:PORT. A listener on the loopback's PORT, 127.0.0.1 and ::1
  /// (from 1024; on no other address, whatever allow_access says; on 127.0.0.1 alone where the computer has no ::1)
  /// whose connections and datagrams go to HOST:PORT, an address or a domain name, through the connected profile:
  /// routed as the local proxy's traffic is, but never sniffed and never taken by the DNS hijack, so a forward to
  /// a DNS server reaches that server. HOST is a server, never this computer: no loopback address, not localhost
  /// or a name under it. At most 64, no port twice for a network, none the local proxy's (mixed_port):
  /// INVALID_ARGUMENT. The core takes them when it starts: a change is applied by the next Connect, which fails,
  /// naming the port and the forward, where another program holds a forward's port. A custom config profile has none.
  /// A forward asks for no login. A TCP forward on Linux takes the connections of the user who called Connect and
  /// closes every other user's (the core looks up the socket a connection came out of); one whose client sent and
  /// closed at once (echo x > /dev/tcp/127.0.0.1/PORT, nc -q0) is closed too, its socket being nobody's by then:
  /// a client keeps the connection open until it is answered. Elsewhere (Windows) every local user reaches a TCP
  /// forward. A UDP forward (udp, both) can be used by any program of any user of the computer, everywhere: nothing
  /// in a datagram tells whose it is. Beside mixed_password, and in a daemon that serves other users than its own
  /// (a system service), a forward that every local user can use is taken only with the word any-local-user after
  /// its line ("udp:5353=1.1.1.1:53 any-local-user"), which says that this is meant; on a line of TCP alone that
  /// is its user's (Linux) the word is refused: it would open nothing. What is refused is INVALID_ARGUMENT,
  /// whichever of the settings comes second (they are checked together where they are written), and Connect
  /// refuses a config that has it
  @$pb.TagNumber(32)
  $core.String get forwards => $_getSZ(31);
  @$pb.TagNumber(32)
  set forwards($core.String value) => $_setString(31, value);
  @$pb.TagNumber(32)
  $core.bool hasForwards() => $_has(31);
  @$pb.TagNumber(32)
  void clearForwards() => $_clearField(32);

  /// the address the connection's test asks (TestConnection, the profiles' URL test, the watchdog), http:// or https://
  @$pb.TagNumber(33)
  $core.String get connectionTestUrl => $_getSZ(32);
  @$pb.TagNumber(33)
  set connectionTestUrl($core.String value) => $_setString(32, value);
  @$pb.TagNumber(33)
  $core.bool hasConnectionTestUrl() => $_has(32);
  @$pb.TagNumber(33)
  void clearConnectionTestUrl() => $_clearField(33);

  /// honest connect: a program's connection is told open only once the node has reached its destination, where the
  /// node says it has (niko-ack) and nothing in the config needs the connection's first bytes. Connection.honest_off
  /// tells whether it holds
  @$pb.TagNumber(34)
  $core.bool get honestConnect => $_getBF(33);
  @$pb.TagNumber(34)
  set honestConnect($core.bool value) => $_setBool(33, value);
  @$pb.TagNumber(34)
  $core.bool hasHonestConnect() => $_has(33);
  @$pb.TagNumber(34)
  void clearHonestConnect() => $_clearField(34);

  /// the resolvers of the DNS tunnels whose link leaves them to the client, taken by the next Connect: dnstt's, "auto"
  /// (the default one) or https://…, tls://host, tcp://host, udp://host; and MasterDnsVPN's and slipstream's, "auto"
  /// (the computer's own and the signed lists') or addresses, a line each (slipstream takes the first four that are
  /// exact)
  @$pb.TagNumber(35)
  $core.String get raycontrolDnsttResolver => $_getSZ(34);
  @$pb.TagNumber(35)
  set raycontrolDnsttResolver($core.String value) => $_setString(34, value);
  @$pb.TagNumber(35)
  $core.bool hasRaycontrolDnsttResolver() => $_has(34);
  @$pb.TagNumber(35)
  void clearRaycontrolDnsttResolver() => $_clearField(35);

  @$pb.TagNumber(36)
  $core.String get raycontrolMasterDnsResolvers => $_getSZ(35);
  @$pb.TagNumber(36)
  set raycontrolMasterDnsResolvers($core.String value) =>
      $_setString(35, value);
  @$pb.TagNumber(36)
  $core.bool hasRaycontrolMasterDnsResolvers() => $_has(35);
  @$pb.TagNumber(36)
  void clearRaycontrolMasterDnsResolvers() => $_clearField(36);

  /// a node's profile that stopped working here, its credentials current: the node's others are tested and the
  /// quickest of those that work is connected, and selected where the failed one was. On by default
  @$pb.TagNumber(37)
  $core.bool get raycontrolAutoSwitch => $_getBF(36);
  @$pb.TagNumber(37)
  set raycontrolAutoSwitch($core.bool value) => $_setBool(36, value);
  @$pb.TagNumber(37)
  $core.bool hasRaycontrolAutoSwitch() => $_has(36);
  @$pb.TagNumber(37)
  void clearRaycontrolAutoSwitch() => $_clearField(37);

  /// the traffic of each profile is counted (Profile.up). On by default
  @$pb.TagNumber(38)
  $core.bool get profileTrafficStatistics => $_getBF(37);
  @$pb.TagNumber(38)
  set profileTrafficStatistics($core.bool value) => $_setBool(37, value);
  @$pb.TagNumber(38)
  $core.bool hasProfileTrafficStatistics() => $_has(37);
  @$pb.TagNumber(38)
  void clearProfileTrafficStatistics() => $_clearField(38);

  /// the ports of this computer the user's other devices reach over the nodes' LANs (lan-v1), on 127.0.0.1: single ports
  /// and ranges ("22, 8000-8080"), empty for none; never Niko's own listeners. A running core takes a change at once
  @$pb.TagNumber(39)
  $core.String get lanInboundPorts => $_getSZ(38);
  @$pb.TagNumber(39)
  set lanInboundPorts($core.String value) => $_setString(38, value);
  @$pb.TagNumber(39)
  $core.bool hasLanInboundPorts() => $_has(38);
  @$pb.TagNumber(39)
  void clearLanInboundPorts() => $_clearField(39);

  /// a node of the user's own in the Yggdrasil mesh (experimental): its addresses, 200::/7, go there from the programs, in
  /// VPN mode and through the local proxy. Off by default; its key is made by the daemon when it is first on, and stays
  @$pb.TagNumber(40)
  $core.bool get yggdrasilEnabled => $_getBF(39);
  @$pb.TagNumber(40)
  set yggdrasilEnabled($core.bool value) => $_setBool(39, value);
  @$pb.TagNumber(40)
  $core.bool hasYggdrasilEnabled() => $_has(39);
  @$pb.TagNumber(40)
  void clearYggdrasilEnabled() => $_clearField(40);

  /// the peers it links with, a line each: tls://host:port, tcp://, quic://, ws://, wss://; empty lines and those that
  /// begin with # are none. In proxy mode a quic:// peer by its name is left out
  @$pb.TagNumber(41)
  $core.String get yggdrasilPeers => $_getSZ(40);
  @$pb.TagNumber(41)
  set yggdrasilPeers($core.String value) => $_setString(40, value);
  @$pb.TagNumber(41)
  $core.bool hasYggdrasilPeers() => $_has(40);
  @$pb.TagNumber(41)
  void clearYggdrasilPeers() => $_clearField(41);

  /// the links go through the connected profile
  @$pb.TagNumber(42)
  $core.bool get yggdrasilPeersViaProxy => $_getBF(41);
  @$pb.TagNumber(42)
  set yggdrasilPeersViaProxy($core.bool value) => $_setBool(41, value);
  @$pb.TagNumber(42)
  $core.bool hasYggdrasilPeersViaProxy() => $_has(41);
  @$pb.TagNumber(42)
  void clearYggdrasilPeersViaProxy() => $_clearField(42);

  /// the tls:// links look like Chrome's. On by default
  @$pb.TagNumber(43)
  $core.bool get yggdrasilTlsChrome => $_getBF(42);
  @$pb.TagNumber(43)
  set yggdrasilTlsChrome($core.bool value) => $_setBool(42, value);
  @$pb.TagNumber(43)
  $core.bool hasYggdrasilTlsChrome() => $_has(42);
  @$pb.TagNumber(43)
  void clearYggdrasilTlsChrome() => $_clearField(43);

  /// the ports of this computer anybody in the mesh reaches, on 127.0.0.1: single ports and ranges, empty for none; never
  /// Niko's own listeners
  @$pb.TagNumber(44)
  $core.String get yggdrasilInboundPorts => $_getSZ(43);
  @$pb.TagNumber(44)
  set yggdrasilInboundPorts($core.String value) => $_setString(43, value);
  @$pb.TagNumber(44)
  $core.bool hasYggdrasilInboundPorts() => $_has(43);
  @$pb.TagNumber(44)
  void clearYggdrasilInboundPorts() => $_clearField(44);

  /// this computer's address in the mesh; empty with the node off. Read alone: UpdateSettings refuses it
  @$pb.TagNumber(45)
  $core.String get yggdrasilAddress => $_getSZ(44);
  @$pb.TagNumber(45)
  set yggdrasilAddress($core.String value) => $_setString(44, value);
  @$pb.TagNumber(45)
  $core.bool hasYggdrasilAddress() => $_has(44);
  @$pb.TagNumber(45)
  void clearYggdrasilAddress() => $_clearField(45);

  /// in a network the user trusts (GetHomeNetworks) their devices on the nodes' LANs link to each other directly. Off by
  /// default; a change of it, of the network or of the trusted ones starts nothing again
  @$pb.TagNumber(46)
  $core.bool get lanDirect => $_getBF(45);
  @$pb.TagNumber(46)
  set lanDirect($core.bool value) => $_setBool(45, value);
  @$pb.TagNumber(46)
  $core.bool hasLanDirect() => $_has(45);
  @$pb.TagNumber(46)
  void clearLanDirect() => $_clearField(46);
}

class SettingsUpdate extends $pb.GeneratedMessage {
  factory SettingsUpdate({
    Settings? settings,
    $core.Iterable<$core.String>? fields,
  }) {
    final result = SettingsUpdate._();
    if (settings != null) result.settings = settings;
    if (fields != null) result.fields.addAll(fields);
    return result;
  }

  SettingsUpdate._();

  factory SettingsUpdate.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsUpdate()..mergeFromBuffer(data, registry);
  factory SettingsUpdate.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SettingsUpdate()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SettingsUpdate',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: SettingsUpdate.$_createMessage)
    ..aOM<Settings>(1, _omitFieldNames ? '' : 'settings',
        subBuilder: Settings.$_createMessage)
    ..pPS(2, _omitFieldNames ? '' : 'fields')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsUpdate clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SettingsUpdate copyWith(void Function(SettingsUpdate) updates) =>
      super.copyWith((message) => updates(message as SettingsUpdate))
          as SettingsUpdate;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SettingsUpdate() / SettingsUpdate.new instead')
  static SettingsUpdate create() => SettingsUpdate._();
  static $pb.GeneratedMessage $_createMessage() => SettingsUpdate._();
  @$core.override
  SettingsUpdate createEmptyInstance() => SettingsUpdate._();
  @$core.pragma('dart2js:noInline')
  static SettingsUpdate getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SettingsUpdate>(
          SettingsUpdate.$_createMessage);
  static SettingsUpdate? _defaultInstance;

  @$pb.TagNumber(1)
  Settings get settings => $_getN(0);
  @$pb.TagNumber(1)
  set settings(Settings value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasSettings() => $_has(0);
  @$pb.TagNumber(1)
  void clearSettings() => $_clearField(1);
  @$pb.TagNumber(1)
  Settings ensureSettings() => $_ensure(0);

  /// the names of the fields that change, as this file has them (mixed_port); the others' values are not read
  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get fields => $_getList(1);
}

class ProfileIds extends $pb.GeneratedMessage {
  factory ProfileIds({
    $core.Iterable<$fixnum.Int64>? ids,
  }) {
    final result = ProfileIds._();
    if (ids != null) result.ids.addAll(ids);
    return result;
  }

  ProfileIds._();

  factory ProfileIds.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileIds()..mergeFromBuffer(data, registry);
  factory ProfileIds.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ProfileIds()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ProfileIds',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ProfileIds.$_createMessage)
    ..p<$fixnum.Int64>(1, _omitFieldNames ? '' : 'ids', $pb.PbFieldType.K6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileIds clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ProfileIds copyWith(void Function(ProfileIds) updates) =>
      super.copyWith((message) => updates(message as ProfileIds)) as ProfileIds;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ProfileIds() / ProfileIds.new instead')
  static ProfileIds create() => ProfileIds._();
  static $pb.GeneratedMessage $_createMessage() => ProfileIds._();
  @$core.override
  ProfileIds createEmptyInstance() => ProfileIds._();
  @$core.pragma('dart2js:noInline')
  static ProfileIds getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ProfileIds>(ProfileIds.$_createMessage);
  static ProfileIds? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$fixnum.Int64> get ids => $_getList(0);
}

class MoveRequest extends $pb.GeneratedMessage {
  factory MoveRequest({
    $core.Iterable<$fixnum.Int64>? ids,
    $fixnum.Int64? groupId,
    $fixnum.Int64? before,
  }) {
    final result = MoveRequest._();
    if (ids != null) result.ids.addAll(ids);
    if (groupId != null) result.groupId = groupId;
    if (before != null) result.before = before;
    return result;
  }

  MoveRequest._();

  factory MoveRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MoveRequest()..mergeFromBuffer(data, registry);
  factory MoveRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MoveRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MoveRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: MoveRequest.$_createMessage)
    ..p<$fixnum.Int64>(1, _omitFieldNames ? '' : 'ids', $pb.PbFieldType.K6)
    ..aInt64(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'before')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MoveRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MoveRequest copyWith(void Function(MoveRequest) updates) =>
      super.copyWith((message) => updates(message as MoveRequest))
          as MoveRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MoveRequest() / MoveRequest.new instead')
  static MoveRequest create() => MoveRequest._();
  static $pb.GeneratedMessage $_createMessage() => MoveRequest._();
  @$core.override
  MoveRequest createEmptyInstance() => MoveRequest._();
  @$core.pragma('dart2js:noInline')
  static MoveRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MoveRequest>(
          MoveRequest.$_createMessage);
  static MoveRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$fixnum.Int64> get ids => $_getList(0);

  /// the group they go into
  @$pb.TagNumber(2)
  $fixnum.Int64 get groupId => $_getI64(1);
  @$pb.TagNumber(2)
  set groupId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  /// the profile of that group they go before; 0: at its end
  @$pb.TagNumber(3)
  $fixnum.Int64 get before => $_getI64(2);
  @$pb.TagNumber(3)
  set before($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBefore() => $_has(2);
  @$pb.TagNumber(3)
  void clearBefore() => $_clearField(3);
}

class ImportInput extends $pb.GeneratedMessage {
  factory ImportInput({
    $core.String? text,
    $core.List<$core.int>? file,
    $core.String? fileName,
  }) {
    final result = ImportInput._();
    if (text != null) result.text = text;
    if (file != null) result.file = file;
    if (fileName != null) result.fileName = fileName;
    return result;
  }

  ImportInput._();

  factory ImportInput.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ImportInput()..mergeFromBuffer(data, registry);
  factory ImportInput.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ImportInput()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ImportInput',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ImportInput.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'file', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'fileName')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ImportInput clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ImportInput copyWith(void Function(ImportInput) updates) =>
      super.copyWith((message) => updates(message as ImportInput))
          as ImportInput;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ImportInput() / ImportInput.new instead')
  static ImportInput create() => ImportInput._();
  static $pb.GeneratedMessage $_createMessage() => ImportInput._();
  @$core.override
  ImportInput createEmptyInstance() => ImportInput._();
  @$core.pragma('dart2js:noInline')
  static ImportInput getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ImportInput>(
          ImportInput.$_createMessage);
  static ImportInput? _defaultInstance;

  /// a paste, the clipboard, a QR code's text
  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);

  /// a file's content, which the window read (the daemon reads no path); taken where text is empty, as the app reads
  /// a file: a Clash config, a WireGuard .conf (its profiles named by the file), JSON, base64 of links or links; a
  /// .zip (by file_name, in any case) entry by entry so, a .conf's profiles named by the entry's last element, 16 MiB
  /// unpacked and 1000 entries at most. A text is read for its links
  @$pb.TagNumber(2)
  $core.List<$core.int> get file => $_getN(1);
  @$pb.TagNumber(2)
  set file($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasFile() => $_has(1);
  @$pb.TagNumber(2)
  void clearFile() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get fileName => $_getSZ(2);
  @$pb.TagNumber(3)
  set fileName($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasFileName() => $_has(2);
  @$pb.TagNumber(3)
  void clearFileName() => $_clearField(3);
}

class ImportPreview extends $pb.GeneratedMessage {
  factory ImportPreview({
    ImportPreview_Kind? kind,
    $core.Iterable<Profile>? profiles,
    $core.String? subscription,
    NodePreview? node,
  }) {
    final result = ImportPreview._();
    if (kind != null) result.kind = kind;
    if (profiles != null) result.profiles.addAll(profiles);
    if (subscription != null) result.subscription = subscription;
    if (node != null) result.node = node;
    return result;
  }

  ImportPreview._();

  factory ImportPreview.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ImportPreview()..mergeFromBuffer(data, registry);
  factory ImportPreview.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ImportPreview()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ImportPreview',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ImportPreview.$_createMessage)
    ..aE<ImportPreview_Kind>(1, _omitFieldNames ? '' : 'kind',
        enumValues: ImportPreview_Kind.values)
    ..pPM<Profile>(2, _omitFieldNames ? '' : 'profiles',
        subBuilder: Profile.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'subscription')
    ..aOM<NodePreview>(4, _omitFieldNames ? '' : 'node',
        subBuilder: NodePreview.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ImportPreview clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ImportPreview copyWith(void Function(ImportPreview) updates) =>
      super.copyWith((message) => updates(message as ImportPreview))
          as ImportPreview;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ImportPreview() / ImportPreview.new instead')
  static ImportPreview create() => ImportPreview._();
  static $pb.GeneratedMessage $_createMessage() => ImportPreview._();
  @$core.override
  ImportPreview createEmptyInstance() => ImportPreview._();
  @$core.pragma('dart2js:noInline')
  static ImportPreview getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ImportPreview>(
          ImportPreview.$_createMessage);
  static ImportPreview? _defaultInstance;

  /// NODE: a raycontrol node's invite or device package, whose import comes with the nodes
  @$pb.TagNumber(1)
  ImportPreview_Kind get kind => $_getN(0);
  @$pb.TagNumber(1)
  set kind(ImportPreview_Kind value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasKind() => $_has(0);
  @$pb.TagNumber(1)
  void clearKind() => $_clearField(1);

  /// the profiles an import would add, as rows without ids
  @$pb.TagNumber(2)
  $pb.PbList<Profile> get profiles => $_getList(1);

  /// the subscription's link, with kind SUBSCRIPTION: its import makes a group of it
  @$pb.TagNumber(3)
  $core.String get subscription => $_getSZ(2);
  @$pb.TagNumber(3)
  set subscription($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSubscription() => $_has(2);
  @$pb.TagNumber(3)
  void clearSubscription() => $_clearField(3);

  /// the node, with kind NODE: what the window says before the import
  @$pb.TagNumber(4)
  NodePreview get node => $_getN(3);
  @$pb.TagNumber(4)
  set node(NodePreview value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasNode() => $_has(3);
  @$pb.TagNumber(4)
  void clearNode() => $_clearField(4);
  @$pb.TagNumber(4)
  NodePreview ensureNode() => $_ensure(3);
}

/// What an invite or a device package names (D-ADD-06, -07); INVALID_ARGUMENT from Recognize where it does not read.
class NodePreview extends $pb.GeneratedMessage {
  factory NodePreview({
    $core.bool? invite,
    $core.String? host,
    $core.String? dnsName,
    $core.bool? pinRequired,
    $fixnum.Int64? expires,
    $core.bool? replaces,
    $core.String? knownHost,
  }) {
    final result = NodePreview._();
    if (invite != null) result.invite = invite;
    if (host != null) result.host = host;
    if (dnsName != null) result.dnsName = dnsName;
    if (pinRequired != null) result.pinRequired = pinRequired;
    if (expires != null) result.expires = expires;
    if (replaces != null) result.replaces = replaces;
    if (knownHost != null) result.knownHost = knownHost;
    return result;
  }

  NodePreview._();

  factory NodePreview.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodePreview()..mergeFromBuffer(data, registry);
  factory NodePreview.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodePreview()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodePreview',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodePreview.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'invite')
    ..aOS(2, _omitFieldNames ? '' : 'host')
    ..aOS(3, _omitFieldNames ? '' : 'dnsName')
    ..aOB(4, _omitFieldNames ? '' : 'pinRequired')
    ..aInt64(5, _omitFieldNames ? '' : 'expires')
    ..aOB(6, _omitFieldNames ? '' : 'replaces')
    ..aOS(7, _omitFieldNames ? '' : 'knownHost')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodePreview clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodePreview copyWith(void Function(NodePreview) updates) =>
      super.copyWith((message) => updates(message as NodePreview))
          as NodePreview;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodePreview() / NodePreview.new instead')
  static NodePreview create() => NodePreview._();
  static $pb.GeneratedMessage $_createMessage() => NodePreview._();
  @$core.override
  NodePreview createEmptyInstance() => NodePreview._();
  @$core.pragma('dart2js:noInline')
  static NodePreview getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NodePreview>(
          NodePreview.$_createMessage);
  static NodePreview? _defaultInstance;

  /// an invite (it registers this computer), else a device package
  @$pb.TagNumber(1)
  $core.bool get invite => $_getBF(0);
  @$pb.TagNumber(1)
  set invite($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasInvite() => $_has(0);
  @$pb.TagNumber(1)
  void clearInvite() => $_clearField(1);

  /// the node's host and name (names-v1, "" for none)
  @$pb.TagNumber(2)
  $core.String get host => $_getSZ(1);
  @$pb.TagNumber(2)
  set host($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHost() => $_has(1);
  @$pb.TagNumber(2)
  void clearHost() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get dnsName => $_getSZ(2);
  @$pb.TagNumber(3)
  set dnsName($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDnsName() => $_has(2);
  @$pb.TagNumber(3)
  void clearDnsName() => $_clearField(3);

  /// the invite needs a PIN
  @$pb.TagNumber(4)
  $core.bool get pinRequired => $_getBF(3);
  @$pb.TagNumber(4)
  set pinRequired($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPinRequired() => $_has(3);
  @$pb.TagNumber(4)
  void clearPinRequired() => $_clearField(4);

  /// when the invite expires, Unix seconds; 0: a package's, none
  @$pb.TagNumber(5)
  $fixnum.Int64 get expires => $_getI64(4);
  @$pb.TagNumber(5)
  set expires($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasExpires() => $_has(4);
  @$pb.TagNumber(5)
  void clearExpires() => $_clearField(5);

  /// a node kept already: the import replaces its device key (and its admin access), its group and profiles stay;
  /// known_host is its host where the new one is another (a moved node, or someone else's link)
  @$pb.TagNumber(6)
  $core.bool get replaces => $_getBF(5);
  @$pb.TagNumber(6)
  set replaces($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasReplaces() => $_has(5);
  @$pb.TagNumber(6)
  void clearReplaces() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get knownHost => $_getSZ(6);
  @$pb.TagNumber(7)
  set knownHost($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasKnownHost() => $_has(6);
  @$pb.TagNumber(7)
  void clearKnownHost() => $_clearField(7);
}

class NodeId extends $pb.GeneratedMessage {
  factory NodeId({
    $core.String? id,
  }) {
    final result = NodeId._();
    if (id != null) result.id = id;
    return result;
  }

  NodeId._();

  factory NodeId.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeId()..mergeFromBuffer(data, registry);
  factory NodeId.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeId()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeId',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeId.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeId clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeId copyWith(void Function(NodeId) updates) =>
      super.copyWith((message) => updates(message as NodeId)) as NodeId;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeId() / NodeId.new instead')
  static NodeId create() => NodeId._();
  static $pb.GeneratedMessage $_createMessage() => NodeId._();
  @$core.override
  NodeId createEmptyInstance() => NodeId._();
  @$core.pragma('dart2js:noInline')
  static NodeId getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NodeId>(NodeId.$_createMessage);
  static NodeId? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class NodeList extends $pb.GeneratedMessage {
  factory NodeList({
    $core.Iterable<Node>? nodes,
  }) {
    final result = NodeList._();
    if (nodes != null) result.nodes.addAll(nodes);
    return result;
  }

  NodeList._();

  factory NodeList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeList()..mergeFromBuffer(data, registry);
  factory NodeList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeList()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeList',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeList.$_createMessage)
    ..pPM<Node>(1, _omitFieldNames ? '' : 'nodes',
        subBuilder: Node.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeList copyWith(void Function(NodeList) updates) =>
      super.copyWith((message) => updates(message as NodeList)) as NodeList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeList() / NodeList.new instead')
  static NodeList create() => NodeList._();
  static $pb.GeneratedMessage $_createMessage() => NodeList._();
  @$core.override
  NodeList createEmptyInstance() => NodeList._();
  @$core.pragma('dart2js:noInline')
  static NodeList getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NodeList>(NodeList.$_createMessage);
  static NodeList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Node> get nodes => $_getList(0);
}

/// A raycontrol node as its package and last subscription have it: what its card shows (D-NODE-01…07, D-MAIN-13).
class Node extends $pb.GeneratedMessage {
  factory Node({
    $core.String? id,
    $core.String? host,
    $core.String? name,
    $core.String? note,
    $fixnum.Int64? groupId,
    $core.int? profiles,
    $core.String? dnsName,
    $core.bool? admin,
    $core.bool? subscription,
    $fixnum.Int64? updated,
    $fixnum.Int64? expires,
    $fixnum.Int64? nextUpdate,
    $core.bool? refused,
    $core.int? failed,
    $core.String? error,
    NodeTraffic? traffic,
    $core.String? minVersion,
    $core.bool? refusedVersion,
    $fixnum.Int64? clockSkew,
    $core.bool? updating,
    $core.bool? unreadable,
    $core.bool? provenOnly,
    NodeLan? lan,
  }) {
    final result = Node._();
    if (id != null) result.id = id;
    if (host != null) result.host = host;
    if (name != null) result.name = name;
    if (note != null) result.note = note;
    if (groupId != null) result.groupId = groupId;
    if (profiles != null) result.profiles = profiles;
    if (dnsName != null) result.dnsName = dnsName;
    if (admin != null) result.admin = admin;
    if (subscription != null) result.subscription = subscription;
    if (updated != null) result.updated = updated;
    if (expires != null) result.expires = expires;
    if (nextUpdate != null) result.nextUpdate = nextUpdate;
    if (refused != null) result.refused = refused;
    if (failed != null) result.failed = failed;
    if (error != null) result.error = error;
    if (traffic != null) result.traffic = traffic;
    if (minVersion != null) result.minVersion = minVersion;
    if (refusedVersion != null) result.refusedVersion = refusedVersion;
    if (clockSkew != null) result.clockSkew = clockSkew;
    if (updating != null) result.updating = updating;
    if (unreadable != null) result.unreadable = unreadable;
    if (provenOnly != null) result.provenOnly = provenOnly;
    if (lan != null) result.lan = lan;
    return result;
  }

  Node._();

  factory Node.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Node()..mergeFromBuffer(data, registry);
  factory Node.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Node()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Node',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Node.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'host')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..aOS(4, _omitFieldNames ? '' : 'note')
    ..aInt64(5, _omitFieldNames ? '' : 'groupId')
    ..aI(6, _omitFieldNames ? '' : 'profiles')
    ..aOS(7, _omitFieldNames ? '' : 'dnsName')
    ..aOB(8, _omitFieldNames ? '' : 'admin')
    ..aOB(9, _omitFieldNames ? '' : 'subscription')
    ..aInt64(10, _omitFieldNames ? '' : 'updated')
    ..aInt64(11, _omitFieldNames ? '' : 'expires')
    ..aInt64(12, _omitFieldNames ? '' : 'nextUpdate')
    ..aOB(13, _omitFieldNames ? '' : 'refused')
    ..aI(14, _omitFieldNames ? '' : 'failed')
    ..aOS(15, _omitFieldNames ? '' : 'error')
    ..aOM<NodeTraffic>(16, _omitFieldNames ? '' : 'traffic',
        subBuilder: NodeTraffic.$_createMessage)
    ..aOS(17, _omitFieldNames ? '' : 'minVersion')
    ..aOB(18, _omitFieldNames ? '' : 'refusedVersion')
    ..aInt64(19, _omitFieldNames ? '' : 'clockSkew')
    ..aOB(20, _omitFieldNames ? '' : 'updating')
    ..aOB(21, _omitFieldNames ? '' : 'unreadable')
    ..aOB(22, _omitFieldNames ? '' : 'provenOnly')
    ..aOM<NodeLan>(23, _omitFieldNames ? '' : 'lan',
        subBuilder: NodeLan.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Node clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Node copyWith(void Function(Node) updates) =>
      super.copyWith((message) => updates(message as Node)) as Node;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Node() / Node.new instead')
  static Node create() => Node._();
  static $pb.GeneratedMessage $_createMessage() => Node._();
  @$core.override
  Node createEmptyInstance() => Node._();
  @$core.pragma('dart2js:noInline')
  static Node getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Node>(Node.$_createMessage);
  static Node? _defaultInstance;

  /// spa.node_id
  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get host => $_getSZ(1);
  @$pb.TagNumber(2)
  set host($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHost() => $_has(1);
  @$pb.TagNumber(2)
  void clearHost() => $_clearField(2);

  /// its admin's name for it, else "raycontrol · " and its host (D-NODE-01); note, what its owner tells its users (D-NODE-03)
  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get note => $_getSZ(3);
  @$pb.TagNumber(4)
  set note($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasNote() => $_has(3);
  @$pb.TagNumber(4)
  void clearNote() => $_clearField(4);

  /// its group, 0 before its first subscription; how many profiles it has (D-NODE-06: ListProfiles of it)
  @$pb.TagNumber(5)
  $fixnum.Int64 get groupId => $_getI64(4);
  @$pb.TagNumber(5)
  set groupId($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasGroupId() => $_has(4);
  @$pb.TagNumber(5)
  void clearGroupId() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get profiles => $_getIZ(5);
  @$pb.TagNumber(6)
  set profiles($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasProfiles() => $_has(5);
  @$pb.TagNumber(6)
  void clearProfiles() => $_clearField(6);

  /// names-v1: the node's name, "" for none
  @$pb.TagNumber(7)
  $core.String get dnsName => $_getSZ(6);
  @$pb.TagNumber(7)
  set dnsName($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDnsName() => $_has(6);
  @$pb.TagNumber(7)
  void clearDnsName() => $_clearField(7);

  /// the device is an admin of the node: NodeAdminCall reaches its remote API
  @$pb.TagNumber(8)
  $core.bool get admin => $_getBF(7);
  @$pb.TagNumber(8)
  set admin($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasAdmin() => $_has(7);
  @$pb.TagNumber(8)
  void clearAdmin() => $_clearField(8);

  /// the device's subscription, signed by the node's ed25519 and ML-DSA-65 keys, each checked (D-NODE-05)
  @$pb.TagNumber(9)
  $core.bool get subscription => $_getBF(8);
  @$pb.TagNumber(9)
  set subscription($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasSubscription() => $_has(8);
  @$pb.TagNumber(9)
  void clearSubscription() => $_clearField(9);

  /// the last subscription taken and until when it holds (this computer's clock, Unix seconds, 0: none yet), when the
  /// next is fetched (0: not planned) (D-NODE-05, D-MAIN-13)
  @$pb.TagNumber(10)
  $fixnum.Int64 get updated => $_getI64(9);
  @$pb.TagNumber(10)
  set updated($fixnum.Int64 value) => $_setInt64(9, value);
  @$pb.TagNumber(10)
  $core.bool hasUpdated() => $_has(9);
  @$pb.TagNumber(10)
  void clearUpdated() => $_clearField(10);

  @$pb.TagNumber(11)
  $fixnum.Int64 get expires => $_getI64(10);
  @$pb.TagNumber(11)
  set expires($fixnum.Int64 value) => $_setInt64(10, value);
  @$pb.TagNumber(11)
  $core.bool hasExpires() => $_has(10);
  @$pb.TagNumber(11)
  void clearExpires() => $_clearField(11);

  @$pb.TagNumber(12)
  $fixnum.Int64 get nextUpdate => $_getI64(11);
  @$pb.TagNumber(12)
  set nextUpdate($fixnum.Int64 value) => $_setInt64(11, value);
  @$pb.TagNumber(12)
  $core.bool hasNextUpdate() => $_has(11);
  @$pb.TagNumber(12)
  void clearNextUpdate() => $_clearField(12);

  /// the node refused this device (revoked, or another key): no update is planned, a new invite is needed
  @$pb.TagNumber(13)
  $core.bool get refused => $_getBF(12);
  @$pb.TagNumber(13)
  set refused($core.bool value) => $_setBool(12, value);
  @$pb.TagNumber(13)
  $core.bool hasRefused() => $_has(12);
  @$pb.TagNumber(13)
  void clearRefused() => $_clearField(13);

  /// updates failed in a row, the last one's error since the daemon started
  @$pb.TagNumber(14)
  $core.int get failed => $_getIZ(13);
  @$pb.TagNumber(14)
  set failed($core.int value) => $_setSignedInt32(13, value);
  @$pb.TagNumber(14)
  $core.bool hasFailed() => $_has(13);
  @$pb.TagNumber(14)
  void clearFailed() => $_clearField(14);

  @$pb.TagNumber(15)
  $core.String get error => $_getSZ(14);
  @$pb.TagNumber(15)
  set error($core.String value) => $_setString(14, value);
  @$pb.TagNumber(15)
  $core.bool hasError() => $_has(14);
  @$pb.TagNumber(15)
  void clearError() => $_clearField(15);

  /// the traffic used and allowed (bytes) since and until when (Unix seconds, 0: no reset) (D-NODE-04, D-MAIN-13);
  /// none for a user without a limit
  @$pb.TagNumber(16)
  NodeTraffic get traffic => $_getN(15);
  @$pb.TagNumber(16)
  set traffic(NodeTraffic value) => $_setField(16, value);
  @$pb.TagNumber(16)
  $core.bool hasTraffic() => $_has(15);
  @$pb.TagNumber(16)
  void clearTraffic() => $_clearField(16);
  @$pb.TagNumber(16)
  NodeTraffic ensureTraffic() => $_ensure(15);

  /// the node's minimum version of Niko, "" for none; refused_version: no profiles came for this version
  @$pb.TagNumber(17)
  $core.String get minVersion => $_getSZ(16);
  @$pb.TagNumber(17)
  set minVersion($core.String value) => $_setString(16, value);
  @$pb.TagNumber(17)
  $core.bool hasMinVersion() => $_has(16);
  @$pb.TagNumber(17)
  void clearMinVersion() => $_clearField(17);

  @$pb.TagNumber(18)
  $core.bool get refusedVersion => $_getBF(17);
  @$pb.TagNumber(18)
  set refusedVersion($core.bool value) => $_setBool(17, value);
  @$pb.TagNumber(18)
  $core.bool hasRefusedVersion() => $_has(17);
  @$pb.TagNumber(18)
  void clearRefusedVersion() => $_clearField(18);

  /// the node's clock minus this one's (s): over 30 SPA fails
  @$pb.TagNumber(19)
  $fixnum.Int64 get clockSkew => $_getI64(18);
  @$pb.TagNumber(19)
  set clockSkew($fixnum.Int64 value) => $_setInt64(18, value);
  @$pb.TagNumber(19)
  $core.bool hasClockSkew() => $_has(18);
  @$pb.TagNumber(19)
  void clearClockSkew() => $_clearField(19);

  /// an update of it runs now
  @$pb.TagNumber(20)
  $core.bool get updating => $_getBF(19);
  @$pb.TagNumber(20)
  set updating($core.bool value) => $_setBool(19, value);
  @$pb.TagNumber(20)
  $core.bool hasUpdating() => $_has(19);
  @$pb.TagNumber(20)
  void clearUpdating() => $_clearField(20);

  /// its keys were sealed on another machine or by another account: it is to be imported again
  @$pb.TagNumber(21)
  $core.bool get unreadable => $_getBF(20);
  @$pb.TagNumber(21)
  set unreadable($core.bool value) => $_setBool(20, value);
  @$pb.TagNumber(21)
  $core.bool hasUnreadable() => $_has(20);
  @$pb.TagNumber(21)
  void clearUnreadable() => $_clearField(21);

  /// app-attest-v1: its naive takes this user's proven phones only. A computer proves nothing: its naive profiles are
  /// refused here, and an automatic choice leaves them out
  @$pb.TagNumber(22)
  $core.bool get provenOnly => $_getBF(21);
  @$pb.TagNumber(22)
  set provenOnly($core.bool value) => $_setBool(21, value);
  @$pb.TagNumber(22)
  $core.bool hasProvenOnly() => $_has(21);
  @$pb.TagNumber(22)
  void clearProvenOnly() => $_clearField(22);

  /// the user's devices on the node (lan-v1); absent where the node does not offer it and the user never chose
  @$pb.TagNumber(23)
  NodeLan get lan => $_getN(22);
  @$pb.TagNumber(23)
  set lan(NodeLan value) => $_setField(23, value);
  @$pb.TagNumber(23)
  $core.bool hasLan() => $_has(22);
  @$pb.TagNumber(23)
  void clearLan() => $_clearField(23);
  @$pb.TagNumber(23)
  NodeLan ensureLan() => $_ensure(22);
}

class NodeLanRequest extends $pb.GeneratedMessage {
  factory NodeLanRequest({
    $core.String? nodeId,
    $core.bool? show,
  }) {
    final result = NodeLanRequest._();
    if (nodeId != null) result.nodeId = nodeId;
    if (show != null) result.show = show;
    return result;
  }

  NodeLanRequest._();

  factory NodeLanRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeLanRequest()..mergeFromBuffer(data, registry);
  factory NodeLanRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeLanRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeLanRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeLanRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'nodeId')
    ..aOB(2, _omitFieldNames ? '' : 'show')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeLanRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeLanRequest copyWith(void Function(NodeLanRequest) updates) =>
      super.copyWith((message) => updates(message as NodeLanRequest))
          as NodeLanRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeLanRequest() / NodeLanRequest.new instead')
  static NodeLanRequest create() => NodeLanRequest._();
  static $pb.GeneratedMessage $_createMessage() => NodeLanRequest._();
  @$core.override
  NodeLanRequest createEmptyInstance() => NodeLanRequest._();
  @$core.pragma('dart2js:noInline')
  static NodeLanRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NodeLanRequest>(
          NodeLanRequest.$_createMessage);
  static NodeLanRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get nodeId => $_getSZ(0);
  @$pb.TagNumber(1)
  set nodeId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNodeId() => $_has(0);
  @$pb.TagNumber(1)
  void clearNodeId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get show => $_getBF(1);
  @$pb.TagNumber(2)
  set show($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasShow() => $_has(1);
  @$pb.TagNumber(2)
  void clearShow() => $_clearField(2);
}

class NodeLan extends $pb.GeneratedMessage {
  factory NodeLan({
    $core.bool? offered,
    $core.bool? show,
    $core.bool? listed,
    $core.bool? ready,
    $core.int? relayMbps,
    $core.Iterable<NodeLanDevice>? devices,
    $core.bool? restartNeeded,
  }) {
    final result = NodeLan._();
    if (offered != null) result.offered = offered;
    if (show != null) result.show = show;
    if (listed != null) result.listed = listed;
    if (ready != null) result.ready = ready;
    if (relayMbps != null) result.relayMbps = relayMbps;
    if (devices != null) result.devices.addAll(devices);
    if (restartNeeded != null) result.restartNeeded = restartNeeded;
    return result;
  }

  NodeLan._();

  factory NodeLan.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeLan()..mergeFromBuffer(data, registry);
  factory NodeLan.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeLan()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeLan',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeLan.$_createMessage)
    ..aOB(1, _omitFieldNames ? '' : 'offered')
    ..aOB(2, _omitFieldNames ? '' : 'show')
    ..aOB(3, _omitFieldNames ? '' : 'listed')
    ..aOB(4, _omitFieldNames ? '' : 'ready')
    ..aI(5, _omitFieldNames ? '' : 'relayMbps')
    ..pPM<NodeLanDevice>(6, _omitFieldNames ? '' : 'devices',
        subBuilder: NodeLanDevice.$_createMessage)
    ..aOB(7, _omitFieldNames ? '' : 'restartNeeded')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeLan clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeLan copyWith(void Function(NodeLan) updates) =>
      super.copyWith((message) => updates(message as NodeLan)) as NodeLan;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeLan() / NodeLan.new instead')
  static NodeLan create() => NodeLan._();
  static $pb.GeneratedMessage $_createMessage() => NodeLan._();
  @$core.override
  NodeLan createEmptyInstance() => NodeLan._();
  @$core.pragma('dart2js:noInline')
  static NodeLan getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NodeLan>(NodeLan.$_createMessage);
  static NodeLan? _defaultInstance;

  /// the last subscription has it: the node's administrator allows it for the user
  @$pb.TagNumber(1)
  $core.bool get offered => $_getBF(0);
  @$pb.TagNumber(1)
  set offered($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasOffered() => $_has(0);
  @$pb.TagNumber(1)
  void clearOffered() => $_clearField(1);

  /// the user shows this computer
  @$pb.TagNumber(2)
  $core.bool get show => $_getBF(1);
  @$pb.TagNumber(2)
  set show($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasShow() => $_has(1);
  @$pb.TagNumber(2)
  void clearShow() => $_clearField(2);

  /// the node has put this computer on the list; until then a shown one waits (the node takes one change a minute)
  @$pb.TagNumber(3)
  $core.bool get listed => $_getBF(2);
  @$pb.TagNumber(3)
  set listed($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasListed() => $_has(2);
  @$pb.TagNumber(3)
  void clearListed() => $_clearField(3);

  /// the profile the network runs on is there; without it there is none
  @$pb.TagNumber(4)
  $core.bool get ready => $_getBF(3);
  @$pb.TagNumber(4)
  set ready($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasReady() => $_has(3);
  @$pb.TagNumber(4)
  void clearReady() => $_clearField(4);

  /// the ceiling of what the devices send each other through the node, Mbit/s for the user; 0: not through the node
  @$pb.TagNumber(5)
  $core.int get relayMbps => $_getIZ(4);
  @$pb.TagNumber(5)
  set relayMbps($core.int value) => $_setSignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasRelayMbps() => $_has(4);
  @$pb.TagNumber(5)
  void clearRelayMbps() => $_clearField(5);

  /// the user's other devices, once this one is listed
  @$pb.TagNumber(6)
  $pb.PbList<NodeLanDevice> get devices => $_getList(5);

  /// the running core still has the nodes' networks as they were before the last change: the daemon starts it again by
  /// itself, and tries again where it could not; a Connect takes them too
  @$pb.TagNumber(7)
  $core.bool get restartNeeded => $_getBF(6);
  @$pb.TagNumber(7)
  set restartNeeded($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasRestartNeeded() => $_has(6);
  @$pb.TagNumber(7)
  void clearRestartNeeded() => $_clearField(7);
}

class HomeNetwork extends $pb.GeneratedMessage {
  factory HomeNetwork({
    $core.String? key,
    $core.String? name,
  }) {
    final result = HomeNetwork._();
    if (key != null) result.key = key;
    if (name != null) result.name = name;
    return result;
  }

  HomeNetwork._();

  factory HomeNetwork.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeNetwork()..mergeFromBuffer(data, registry);
  factory HomeNetwork.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeNetwork()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HomeNetwork',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: HomeNetwork.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeNetwork clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeNetwork copyWith(void Function(HomeNetwork) updates) =>
      super.copyWith((message) => updates(message as HomeNetwork))
          as HomeNetwork;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HomeNetwork() / HomeNetwork.new instead')
  static HomeNetwork create() => HomeNetwork._();
  static $pb.GeneratedMessage $_createMessage() => HomeNetwork._();
  @$core.override
  HomeNetwork createEmptyInstance() => HomeNetwork._();
  @$core.pragma('dart2js:noInline')
  static HomeNetwork getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HomeNetwork>(
          HomeNetwork.$_createMessage);
  static HomeNetwork? _defaultInstance;

  /// what it is known by: its router, a hash
  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);
}

class HomeNetworkKey extends $pb.GeneratedMessage {
  factory HomeNetworkKey({
    $core.String? key,
  }) {
    final result = HomeNetworkKey._();
    if (key != null) result.key = key;
    return result;
  }

  HomeNetworkKey._();

  factory HomeNetworkKey.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeNetworkKey()..mergeFromBuffer(data, registry);
  factory HomeNetworkKey.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeNetworkKey()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HomeNetworkKey',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: HomeNetworkKey.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeNetworkKey clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeNetworkKey copyWith(void Function(HomeNetworkKey) updates) =>
      super.copyWith((message) => updates(message as HomeNetworkKey))
          as HomeNetworkKey;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HomeNetworkKey() / HomeNetworkKey.new instead')
  static HomeNetworkKey create() => HomeNetworkKey._();
  static $pb.GeneratedMessage $_createMessage() => HomeNetworkKey._();
  @$core.override
  HomeNetworkKey createEmptyInstance() => HomeNetworkKey._();
  @$core.pragma('dart2js:noInline')
  static HomeNetworkKey getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HomeNetworkKey>(
          HomeNetworkKey.$_createMessage);
  static HomeNetworkKey? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);
}

class HomeNetworks extends $pb.GeneratedMessage {
  factory HomeNetworks({
    $core.Iterable<HomeNetwork>? networks,
    $core.String? interface,
    $core.String? router,
    $core.String? key,
    $core.bool? active,
  }) {
    final result = HomeNetworks._();
    if (networks != null) result.networks.addAll(networks);
    if (interface != null) result.interface = interface;
    if (router != null) result.router = router;
    if (key != null) result.key = key;
    if (active != null) result.active = active;
    return result;
  }

  HomeNetworks._();

  factory HomeNetworks.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeNetworks()..mergeFromBuffer(data, registry);
  factory HomeNetworks.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      HomeNetworks()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HomeNetworks',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: HomeNetworks.$_createMessage)
    ..pPM<HomeNetwork>(1, _omitFieldNames ? '' : 'networks',
        subBuilder: HomeNetwork.$_createMessage)
    ..aOS(2, _omitFieldNames ? '' : 'interface')
    ..aOS(3, _omitFieldNames ? '' : 'router')
    ..aOS(4, _omitFieldNames ? '' : 'key')
    ..aOB(5, _omitFieldNames ? '' : 'active')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeNetworks clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HomeNetworks copyWith(void Function(HomeNetworks) updates) =>
      super.copyWith((message) => updates(message as HomeNetworks))
          as HomeNetworks;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use HomeNetworks() / HomeNetworks.new instead')
  static HomeNetworks create() => HomeNetworks._();
  static $pb.GeneratedMessage $_createMessage() => HomeNetworks._();
  @$core.override
  HomeNetworks createEmptyInstance() => HomeNetworks._();
  @$core.pragma('dart2js:noInline')
  static HomeNetworks getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HomeNetworks>(
          HomeNetworks.$_createMessage);
  static HomeNetworks? _defaultInstance;

  /// the trusted ones, in the order they were added
  @$pb.TagNumber(1)
  $pb.PbList<HomeNetwork> get networks => $_getList(0);

  /// the network this computer is in: its interface, "" for none, and its router's address
  @$pb.TagNumber(2)
  $core.String get interface => $_getSZ(1);
  @$pb.TagNumber(2)
  set interface($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasInterface() => $_has(1);
  @$pb.TagNumber(2)
  void clearInterface() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get router => $_getSZ(2);
  @$pb.TagNumber(3)
  set router($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRouter() => $_has(2);
  @$pb.TagNumber(3)
  void clearRouter() => $_clearField(3);

  /// its key; "" for a network that cannot be told from another (no IPv4 router, or one without a hardware address: a
  /// modem, another VPN), which cannot be trusted
  @$pb.TagNumber(4)
  $core.String get key => $_getSZ(3);
  @$pb.TagNumber(4)
  set key($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearKey() => $_clearField(4);

  /// the running core looks for the user's devices there now
  @$pb.TagNumber(5)
  $core.bool get active => $_getBF(4);
  @$pb.TagNumber(5)
  set active($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasActive() => $_has(4);
  @$pb.TagNumber(5)
  void clearActive() => $_clearField(5);
}

class NodeLanDevice extends $pb.GeneratedMessage {
  factory NodeLanDevice({
    $core.String? name,
    $core.String? host,
    $core.String? address,
  }) {
    final result = NodeLanDevice._();
    if (name != null) result.name = name;
    if (host != null) result.host = host;
    if (address != null) result.address = address;
    return result;
  }

  NodeLanDevice._();

  factory NodeLanDevice.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeLanDevice()..mergeFromBuffer(data, registry);
  factory NodeLanDevice.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeLanDevice()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeLanDevice',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeLanDevice.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'host')
    ..aOS(3, _omitFieldNames ? '' : 'address')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeLanDevice clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeLanDevice copyWith(void Function(NodeLanDevice) updates) =>
      super.copyWith((message) => updates(message as NodeLanDevice))
          as NodeLanDevice;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeLanDevice() / NodeLanDevice.new instead')
  static NodeLanDevice create() => NodeLanDevice._();
  static $pb.GeneratedMessage $_createMessage() => NodeLanDevice._();
  @$core.override
  NodeLanDevice createEmptyInstance() => NodeLanDevice._();
  @$core.pragma('dart2js:noInline')
  static NodeLanDevice getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NodeLanDevice>(
          NodeLanDevice.$_createMessage);
  static NodeLanDevice? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  /// where it answers: laptop.ams.niko.internal, and its address
  @$pb.TagNumber(2)
  $core.String get host => $_getSZ(1);
  @$pb.TagNumber(2)
  set host($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHost() => $_has(1);
  @$pb.TagNumber(2)
  void clearHost() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get address => $_getSZ(2);
  @$pb.TagNumber(3)
  set address($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAddress() => $_has(2);
  @$pb.TagNumber(3)
  void clearAddress() => $_clearField(3);
}

class NodeTraffic extends $pb.GeneratedMessage {
  factory NodeTraffic({
    $fixnum.Int64? used,
    $fixnum.Int64? limit,
    $fixnum.Int64? since,
    $fixnum.Int64? reset,
    $core.bool? exhausted,
    $core.bool? nearLimit,
  }) {
    final result = NodeTraffic._();
    if (used != null) result.used = used;
    if (limit != null) result.limit = limit;
    if (since != null) result.since = since;
    if (reset != null) result.reset = reset;
    if (exhausted != null) result.exhausted = exhausted;
    if (nearLimit != null) result.nearLimit = nearLimit;
    return result;
  }

  NodeTraffic._();

  factory NodeTraffic.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeTraffic()..mergeFromBuffer(data, registry);
  factory NodeTraffic.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeTraffic()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeTraffic',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeTraffic.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'used')
    ..aInt64(2, _omitFieldNames ? '' : 'limit')
    ..aInt64(3, _omitFieldNames ? '' : 'since')
    ..aInt64(4, _omitFieldNames ? '' : 'reset')
    ..aOB(5, _omitFieldNames ? '' : 'exhausted')
    ..aOB(6, _omitFieldNames ? '' : 'nearLimit')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeTraffic clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeTraffic copyWith(void Function(NodeTraffic) updates) =>
      super.copyWith((message) => updates(message as NodeTraffic))
          as NodeTraffic;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeTraffic() / NodeTraffic.new instead')
  static NodeTraffic create() => NodeTraffic._();
  static $pb.GeneratedMessage $_createMessage() => NodeTraffic._();
  @$core.override
  NodeTraffic createEmptyInstance() => NodeTraffic._();
  @$core.pragma('dart2js:noInline')
  static NodeTraffic getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NodeTraffic>(
          NodeTraffic.$_createMessage);
  static NodeTraffic? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get used => $_getI64(0);
  @$pb.TagNumber(1)
  set used($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUsed() => $_has(0);
  @$pb.TagNumber(1)
  void clearUsed() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get limit => $_getI64(1);
  @$pb.TagNumber(2)
  set limit($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLimit() => $_has(1);
  @$pb.TagNumber(2)
  void clearLimit() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get since => $_getI64(2);
  @$pb.TagNumber(3)
  set since($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSince() => $_has(2);
  @$pb.TagNumber(3)
  void clearSince() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get reset => $_getI64(3);
  @$pb.TagNumber(4)
  set reset($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasReset() => $_has(3);
  @$pb.TagNumber(4)
  void clearReset() => $_clearField(4);

  /// used up, as the node says: no profiles until the reset
  @$pb.TagNumber(5)
  $core.bool get exhausted => $_getBF(4);
  @$pb.TagNumber(5)
  set exhausted($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasExhausted() => $_has(4);
  @$pb.TagNumber(5)
  void clearExhausted() => $_clearField(5);

  /// 90 % of the limit used
  @$pb.TagNumber(6)
  $core.bool get nearLimit => $_getBF(5);
  @$pb.TagNumber(6)
  set nearLimit($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNearLimit() => $_has(5);
  @$pb.TagNumber(6)
  void clearNearLimit() => $_clearField(6);
}

class NodeAdminRequest extends $pb.GeneratedMessage {
  factory NodeAdminRequest({
    $core.String? nodeId,
    $core.String? method,
    $core.String? body,
  }) {
    final result = NodeAdminRequest._();
    if (nodeId != null) result.nodeId = nodeId;
    if (method != null) result.method = method;
    if (body != null) result.body = body;
    return result;
  }

  NodeAdminRequest._();

  factory NodeAdminRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeAdminRequest()..mergeFromBuffer(data, registry);
  factory NodeAdminRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeAdminRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeAdminRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeAdminRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'nodeId')
    ..aOS(2, _omitFieldNames ? '' : 'method')
    ..aOS(3, _omitFieldNames ? '' : 'body')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeAdminRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeAdminRequest copyWith(void Function(NodeAdminRequest) updates) =>
      super.copyWith((message) => updates(message as NodeAdminRequest))
          as NodeAdminRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeAdminRequest() / NodeAdminRequest.new instead')
  static NodeAdminRequest create() => NodeAdminRequest._();
  static $pb.GeneratedMessage $_createMessage() => NodeAdminRequest._();
  @$core.override
  NodeAdminRequest createEmptyInstance() => NodeAdminRequest._();
  @$core.pragma('dart2js:noInline')
  static NodeAdminRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NodeAdminRequest>(
          NodeAdminRequest.$_createMessage);
  static NodeAdminRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get nodeId => $_getSZ(0);
  @$pb.TagNumber(1)
  set nodeId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNodeId() => $_has(0);
  @$pb.TagNumber(1)
  void clearNodeId() => $_clearField(1);

  /// "ListUsers", "SetUserTraffic", …
  @$pb.TagNumber(2)
  $core.String get method => $_getSZ(1);
  @$pb.TagNumber(2)
  set method($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMethod() => $_has(1);
  @$pb.TagNumber(2)
  void clearMethod() => $_clearField(2);

  /// the method's request in JSON; "" for an empty one
  @$pb.TagNumber(3)
  $core.String get body => $_getSZ(2);
  @$pb.TagNumber(3)
  set body($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBody() => $_has(2);
  @$pb.TagNumber(3)
  void clearBody() => $_clearField(3);
}

class NodeAdminReply extends $pb.GeneratedMessage {
  factory NodeAdminReply({
    $core.String? body,
    $core.String? code,
    $core.String? message,
    $core.bool? lost,
  }) {
    final result = NodeAdminReply._();
    if (body != null) result.body = body;
    if (code != null) result.code = code;
    if (message != null) result.message = message;
    if (lost != null) result.lost = lost;
    return result;
  }

  NodeAdminReply._();

  factory NodeAdminReply.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeAdminReply()..mergeFromBuffer(data, registry);
  factory NodeAdminReply.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeAdminReply()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeAdminReply',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeAdminReply.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'body')
    ..aOS(2, _omitFieldNames ? '' : 'code')
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..aOB(4, _omitFieldNames ? '' : 'lost')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeAdminReply clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeAdminReply copyWith(void Function(NodeAdminReply) updates) =>
      super.copyWith((message) => updates(message as NodeAdminReply))
          as NodeAdminReply;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeAdminReply() / NodeAdminReply.new instead')
  static NodeAdminReply create() => NodeAdminReply._();
  static $pb.GeneratedMessage $_createMessage() => NodeAdminReply._();
  @$core.override
  NodeAdminReply createEmptyInstance() => NodeAdminReply._();
  @$core.pragma('dart2js:noInline')
  static NodeAdminReply getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NodeAdminReply>(
          NodeAdminReply.$_createMessage);
  static NodeAdminReply? _defaultInstance;

  /// the method's answer in JSON (int64 fields are strings there)
  @$pb.TagNumber(1)
  $core.String get body => $_getSZ(0);
  @$pb.TagNumber(1)
  set body($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasBody() => $_has(0);
  @$pb.TagNumber(1)
  void clearBody() => $_clearField(1);

  /// the node's refusal: its Connect code (not_found, failed_precondition, unimplemented for an older node, …) and its
  /// words; "" where it did what was asked
  @$pb.TagNumber(2)
  $core.String get code => $_getSZ(1);
  @$pb.TagNumber(2)
  set code($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCode() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => $_clearField(3);

  /// the request went out and no answer came: it may have taken effect
  @$pb.TagNumber(4)
  $core.bool get lost => $_getBF(3);
  @$pb.TagNumber(4)
  set lost($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLost() => $_has(3);
  @$pb.TagNumber(4)
  void clearLost() => $_clearField(4);
}

/// What a node's subscription enforces here.
class NodeRules extends $pb.GeneratedMessage {
  factory NodeRules({
    $core.String? nodeId,
    $core.String? preset,
    $core.Iterable<NodeRule>? rules,
    RuleLists? lists,
    NodeRulesNews? news,
    $core.bool? restartNeeded,
  }) {
    final result = NodeRules._();
    if (nodeId != null) result.nodeId = nodeId;
    if (preset != null) result.preset = preset;
    if (rules != null) result.rules.addAll(rules);
    if (lists != null) result.lists = lists;
    if (news != null) result.news = news;
    if (restartNeeded != null) result.restartNeeded = restartNeeded;
    return result;
  }

  NodeRules._();

  factory NodeRules.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeRules()..mergeFromBuffer(data, registry);
  factory NodeRules.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeRules()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeRules',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeRules.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'nodeId')
    ..aOS(2, _omitFieldNames ? '' : 'preset')
    ..pPM<NodeRule>(3, _omitFieldNames ? '' : 'rules',
        subBuilder: NodeRule.$_createMessage)
    ..aOM<RuleLists>(4, _omitFieldNames ? '' : 'lists',
        subBuilder: RuleLists.$_createMessage)
    ..aOM<NodeRulesNews>(5, _omitFieldNames ? '' : 'news',
        subBuilder: NodeRulesNews.$_createMessage)
    ..aOB(6, _omitFieldNames ? '' : 'restartNeeded')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeRules clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeRules copyWith(void Function(NodeRules) updates) =>
      super.copyWith((message) => updates(message as NodeRules)) as NodeRules;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeRules() / NodeRules.new instead')
  static NodeRules create() => NodeRules._();
  static $pb.GeneratedMessage $_createMessage() => NodeRules._();
  @$core.override
  NodeRules createEmptyInstance() => NodeRules._();
  @$core.pragma('dart2js:noInline')
  static NodeRules getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NodeRules>(NodeRules.$_createMessage);
  static NodeRules? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get nodeId => $_getSZ(0);
  @$pb.TagNumber(1)
  set nodeId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNodeId() => $_has(0);
  @$pb.TagNumber(1)
  void clearNodeId() => $_clearField(1);

  /// the node's hint of a ready-made set of rules, "" for none
  @$pb.TagNumber(2)
  $core.String get preset => $_getSZ(1);
  @$pb.TagNumber(2)
  set preset($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPreset() => $_has(1);
  @$pb.TagNumber(2)
  void clearPreset() => $_clearField(2);

  /// in the order they act: the first that matches decides
  @$pb.TagNumber(3)
  $pb.PbList<NodeRule> get rules => $_getList(2);

  @$pb.TagNumber(4)
  RuleLists get lists => $_getN(3);
  @$pb.TagNumber(4)
  set lists(RuleLists value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasLists() => $_has(3);
  @$pb.TagNumber(4)
  void clearLists() => $_clearField(4);
  @$pb.TagNumber(4)
  RuleLists ensureLists() => $_ensure(3);

  /// the rules the last update brought new or changed; absent: none so far. The window says each once, by its id
  @$pb.TagNumber(5)
  NodeRulesNews get news => $_getN(4);
  @$pb.TagNumber(5)
  set news(NodeRulesNews value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasNews() => $_has(4);
  @$pb.TagNumber(5)
  void clearNews() => $_clearField(5);
  @$pb.TagNumber(5)
  NodeRulesNews ensureNews() => $_ensure(4);

  /// the core runs a profile of this node with other rules than these: they are in force once it starts again. The
  /// daemon starts it again by itself where it can
  @$pb.TagNumber(6)
  $core.bool get restartNeeded => $_getBF(5);
  @$pb.TagNumber(6)
  set restartNeeded($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasRestartNeeded() => $_has(5);
  @$pb.TagNumber(6)
  void clearRestartNeeded() => $_clearField(6);
}

/// One enforced rule: as the subscription has it, and what the client does about it (libcore/nikorules' PlanRule).
class NodeRule extends $pb.GeneratedMessage {
  factory NodeRule({
    $core.String? set,
    $core.String? action,
    $core.String? relay,
    $core.String? fallback,
    $core.bool? adaptive,
    $core.String? state,
    $core.String? reason,
    $core.String? does,
    $core.int? kinds,
    $core.String? setKind,
    $core.String? setCountry,
    $core.Iterable<$core.String>? setNames,
    OwnSet? own,
    $core.String? relayWay,
    $core.String? relayCountry,
  }) {
    final result = NodeRule._();
    if (set != null) result.set = set;
    if (action != null) result.action = action;
    if (relay != null) result.relay = relay;
    if (fallback != null) result.fallback = fallback;
    if (adaptive != null) result.adaptive = adaptive;
    if (state != null) result.state = state;
    if (reason != null) result.reason = reason;
    if (does != null) result.does = does;
    if (kinds != null) result.kinds = kinds;
    if (setKind != null) result.setKind = setKind;
    if (setCountry != null) result.setCountry = setCountry;
    if (setNames != null) result.setNames.addAll(setNames);
    if (own != null) result.own = own;
    if (relayWay != null) result.relayWay = relayWay;
    if (relayCountry != null) result.relayCountry = relayCountry;
    return result;
  }

  NodeRule._();

  factory NodeRule.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeRule()..mergeFromBuffer(data, registry);
  factory NodeRule.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeRule()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeRule',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeRule.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'set')
    ..aOS(2, _omitFieldNames ? '' : 'action')
    ..aOS(3, _omitFieldNames ? '' : 'relay')
    ..aOS(4, _omitFieldNames ? '' : 'fallback')
    ..aOB(5, _omitFieldNames ? '' : 'adaptive')
    ..aOS(6, _omitFieldNames ? '' : 'state')
    ..aOS(7, _omitFieldNames ? '' : 'reason')
    ..aOS(8, _omitFieldNames ? '' : 'does')
    ..aI(9, _omitFieldNames ? '' : 'kinds')
    ..aOS(10, _omitFieldNames ? '' : 'setKind')
    ..aOS(11, _omitFieldNames ? '' : 'setCountry')
    ..pPS(12, _omitFieldNames ? '' : 'setNames')
    ..aOM<OwnSet>(13, _omitFieldNames ? '' : 'own',
        subBuilder: OwnSet.$_createMessage)
    ..aOS(14, _omitFieldNames ? '' : 'relayWay')
    ..aOS(15, _omitFieldNames ? '' : 'relayCountry')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeRule clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeRule copyWith(void Function(NodeRule) updates) =>
      super.copyWith((message) => updates(message as NodeRule)) as NodeRule;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeRule() / NodeRule.new instead')
  static NodeRule create() => NodeRule._();
  static $pb.GeneratedMessage $_createMessage() => NodeRule._();
  @$core.override
  NodeRule createEmptyInstance() => NodeRule._();
  @$core.pragma('dart2js:noInline')
  static NodeRule getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NodeRule>(NodeRule.$_createMessage);
  static NodeRule? _defaultInstance;

  /// the set's tag: of the lists ("ru-inside-only"), of an app ("ru.gosuslugi"), or the node's own ("own:acme")
  @$pb.TagNumber(1)
  $core.String get set => $_getSZ(0);
  @$pb.TagNumber(1)
  set set($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSet() => $_has(0);
  @$pb.TagNumber(1)
  void clearSet() => $_clearField(1);

  /// block, node, direct or relay; another one as the node wrote it (dropped)
  @$pb.TagNumber(2)
  $core.String get action => $_getSZ(1);
  @$pb.TagNumber(2)
  set action($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAction() => $_has(1);
  @$pb.TagNumber(2)
  void clearAction() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get relay => $_getSZ(2);
  @$pb.TagNumber(3)
  set relay($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRelay() => $_has(2);
  @$pb.TagNumber(3)
  void clearRelay() => $_clearField(3);

  /// relay's: none or node
  @$pb.TagNumber(4)
  $core.String get fallback => $_getSZ(3);
  @$pb.TagNumber(4)
  set fallback($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFallback() => $_has(3);
  @$pb.TagNumber(4)
  void clearFallback() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get adaptive => $_getBF(4);
  @$pb.TagNumber(5)
  set adaptive($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAdaptive() => $_has(4);
  @$pb.TagNumber(5)
  void clearAdaptive() => $_clearField(5);

  /// ok, not-found, waiting or dropped, and why where it is not ok
  @$pb.TagNumber(6)
  $core.String get state => $_getSZ(5);
  @$pb.TagNumber(6)
  set state($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasState() => $_has(5);
  @$pb.TagNumber(6)
  void clearState() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get reason => $_getSZ(6);
  @$pb.TagNumber(7)
  set reason($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasReason() => $_has(6);
  @$pb.TagNumber(7)
  void clearReason() => $_clearField(7);

  /// what it does now: reject, proxy, direct or none
  @$pb.TagNumber(8)
  $core.String get does => $_getSZ(7);
  @$pb.TagNumber(8)
  set does($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasDoes() => $_has(7);
  @$pb.TagNumber(8)
  void clearDoes() => $_clearField(8);

  /// what the set holds: 1 names, 2 subnets
  @$pb.TagNumber(9)
  $core.int get kinds => $_getIZ(8);
  @$pb.TagNumber(9)
  set kinds($core.int value) => $_setSignedInt32(8, value);
  @$pb.TagNumber(9)
  $core.bool hasKinds() => $_has(8);
  @$pb.TagNumber(9)
  void clearKinds() => $_clearField(9);

  /// the set for a person: its kind and country in the lists, an app's names
  @$pb.TagNumber(10)
  $core.String get setKind => $_getSZ(9);
  @$pb.TagNumber(10)
  set setKind($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasSetKind() => $_has(9);
  @$pb.TagNumber(10)
  void clearSetKind() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get setCountry => $_getSZ(10);
  @$pb.TagNumber(11)
  set setCountry($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasSetCountry() => $_has(10);
  @$pb.TagNumber(11)
  void clearSetCountry() => $_clearField(11);

  @$pb.TagNumber(12)
  $pb.PbList<$core.String> get setNames => $_getList(11);

  /// a node's own set's size; absent for a set of the lists, or an own one not here yet
  @$pb.TagNumber(13)
  OwnSet get own => $_getN(12);
  @$pb.TagNumber(13)
  set own(OwnSet value) => $_setField(13, value);
  @$pb.TagNumber(13)
  $core.bool hasOwn() => $_has(12);
  @$pb.TagNumber(13)
  void clearOwn() => $_clearField(13);
  @$pb.TagNumber(13)
  OwnSet ensureOwn() => $_ensure(12);

  /// of an action relay: "entry" where the rule leads to the relay's entry from this computer, and does is what happens
  /// where the entry does not take a connection; else does is all it does, "proof": the entry takes proven phones alone,
  /// or "none": the relay is not the node's now, or has no entry this computer uses
  @$pb.TagNumber(14)
  $core.String get relayWay => $_getSZ(13);
  @$pb.TagNumber(14)
  set relayWay($core.String value) => $_setString(13, value);
  @$pb.TagNumber(14)
  $core.bool hasRelayWay() => $_has(13);
  @$pb.TagNumber(14)
  void clearRelayWay() => $_clearField(14);

  /// the relay's country, two lower-case letters; empty when not known
  @$pb.TagNumber(15)
  $core.String get relayCountry => $_getSZ(14);
  @$pb.TagNumber(15)
  set relayCountry($core.String value) => $_setString(14, value);
  @$pb.TagNumber(15)
  $core.bool hasRelayCountry() => $_has(14);
  @$pb.TagNumber(15)
  void clearRelayCountry() => $_clearField(15);
}

class OwnSet extends $pb.GeneratedMessage {
  factory OwnSet({
    $fixnum.Int64? names,
    $fixnum.Int64? subnets,
    $fixnum.Int64? ipv4,
    $fixnum.Int64? ipv664,
  }) {
    final result = OwnSet._();
    if (names != null) result.names = names;
    if (subnets != null) result.subnets = subnets;
    if (ipv4 != null) result.ipv4 = ipv4;
    if (ipv664 != null) result.ipv664 = ipv664;
    return result;
  }

  OwnSet._();

  factory OwnSet.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OwnSet()..mergeFromBuffer(data, registry);
  factory OwnSet.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      OwnSet()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'OwnSet',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: OwnSet.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'names')
    ..aInt64(2, _omitFieldNames ? '' : 'subnets')
    ..a<$fixnum.Int64>(3, _omitFieldNames ? '' : 'ipv4', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..a<$fixnum.Int64>(4, _omitFieldNames ? '' : 'ipv664', $pb.PbFieldType.OU6,
        protoName: 'ipv6_64', defaultOrMaker: $fixnum.Int64.ZERO)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OwnSet clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OwnSet copyWith(void Function(OwnSet) updates) =>
      super.copyWith((message) => updates(message as OwnSet)) as OwnSet;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use OwnSet() / OwnSet.new instead')
  static OwnSet create() => OwnSet._();
  static $pb.GeneratedMessage $_createMessage() => OwnSet._();
  @$core.override
  OwnSet createEmptyInstance() => OwnSet._();
  @$core.pragma('dart2js:noInline')
  static OwnSet getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<OwnSet>(OwnSet.$_createMessage);
  static OwnSet? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get names => $_getI64(0);
  @$pb.TagNumber(1)
  set names($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNames() => $_has(0);
  @$pb.TagNumber(1)
  void clearNames() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get subnets => $_getI64(1);
  @$pb.TagNumber(2)
  set subnets($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSubnets() => $_has(1);
  @$pb.TagNumber(2)
  void clearSubnets() => $_clearField(2);

  /// the space the subnets cover: IPv4 addresses, of 2^32, and IPv6 /64 blocks, of 2^64 (the largest number: all)
  @$pb.TagNumber(3)
  $fixnum.Int64 get ipv4 => $_getI64(2);
  @$pb.TagNumber(3)
  set ipv4($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasIpv4() => $_has(2);
  @$pb.TagNumber(3)
  void clearIpv4() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get ipv664 => $_getI64(3);
  @$pb.TagNumber(4)
  set ipv664($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasIpv664() => $_has(3);
  @$pb.TagNumber(4)
  void clearIpv664() => $_clearField(4);
}

/// The signed lists the nodes' rules stand on (rules-v1 §3): one state for all of a user's nodes.
class RuleLists extends $pb.GeneratedMessage {
  factory RuleLists({
    $fixnum.Int64? version,
    $fixnum.Int64? issued,
    $core.String? source,
    $core.String? freshness,
    $fixnum.Int64? signed,
    $fixnum.Int64? expires,
    $core.bool? reference,
    $fixnum.Int64? lastOk,
    $fixnum.Int64? lastTry,
    $core.int? failures,
    $core.bool? checking,
    $core.bool? waiting,
    $core.Iterable<RuleAlarm>? alarms,
  }) {
    final result = RuleLists._();
    if (version != null) result.version = version;
    if (issued != null) result.issued = issued;
    if (source != null) result.source = source;
    if (freshness != null) result.freshness = freshness;
    if (signed != null) result.signed = signed;
    if (expires != null) result.expires = expires;
    if (reference != null) result.reference = reference;
    if (lastOk != null) result.lastOk = lastOk;
    if (lastTry != null) result.lastTry = lastTry;
    if (failures != null) result.failures = failures;
    if (checking != null) result.checking = checking;
    if (waiting != null) result.waiting = waiting;
    if (alarms != null) result.alarms.addAll(alarms);
    return result;
  }

  RuleLists._();

  factory RuleLists.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleLists()..mergeFromBuffer(data, registry);
  factory RuleLists.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleLists()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuleLists',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RuleLists.$_createMessage)
    ..a<$fixnum.Int64>(1, _omitFieldNames ? '' : 'version', $pb.PbFieldType.OU6,
        defaultOrMaker: $fixnum.Int64.ZERO)
    ..aInt64(2, _omitFieldNames ? '' : 'issued')
    ..aOS(3, _omitFieldNames ? '' : 'source')
    ..aOS(4, _omitFieldNames ? '' : 'freshness')
    ..aInt64(5, _omitFieldNames ? '' : 'signed')
    ..aInt64(6, _omitFieldNames ? '' : 'expires')
    ..aOB(7, _omitFieldNames ? '' : 'reference')
    ..aInt64(8, _omitFieldNames ? '' : 'lastOk')
    ..aInt64(9, _omitFieldNames ? '' : 'lastTry')
    ..aI(10, _omitFieldNames ? '' : 'failures')
    ..aOB(11, _omitFieldNames ? '' : 'checking')
    ..aOB(12, _omitFieldNames ? '' : 'waiting')
    ..pPM<RuleAlarm>(13, _omitFieldNames ? '' : 'alarms',
        subBuilder: RuleAlarm.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleLists clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleLists copyWith(void Function(RuleLists) updates) =>
      super.copyWith((message) => updates(message as RuleLists)) as RuleLists;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuleLists() / RuleLists.new instead')
  static RuleLists create() => RuleLists._();
  static $pb.GeneratedMessage $_createMessage() => RuleLists._();
  @$core.override
  RuleLists createEmptyInstance() => RuleLists._();
  @$core.pragma('dart2js:noInline')
  static RuleLists getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuleLists>(RuleLists.$_createMessage);
  static RuleLists? _defaultInstance;

  /// the manifest in use: its version (0: none), its build time (Unix seconds) and where it came from (node, github or
  /// snapshot)
  @$pb.TagNumber(1)
  $fixnum.Int64 get version => $_getI64(0);
  @$pb.TagNumber(1)
  set version($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasVersion() => $_has(0);
  @$pb.TagNumber(1)
  void clearVersion() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get issued => $_getI64(1);
  @$pb.TagNumber(2)
  set issued($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasIssued() => $_has(1);
  @$pb.TagNumber(2)
  void clearIssued() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get source => $_getSZ(2);
  @$pb.TagNumber(3)
  set source($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSource() => $_has(2);
  @$pb.TagNumber(3)
  void clearSource() => $_clearField(3);

  /// confirmed, unconfirmed or expired; the signature's times (Unix seconds, 0 while none is confirmed)
  @$pb.TagNumber(4)
  $core.String get freshness => $_getSZ(3);
  @$pb.TagNumber(4)
  set freshness($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFreshness() => $_has(3);
  @$pb.TagNumber(4)
  void clearFreshness() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get signed => $_getI64(4);
  @$pb.TagNumber(5)
  set signed($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSigned() => $_has(4);
  @$pb.TagNumber(5)
  void clearSigned() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get expires => $_getI64(5);
  @$pb.TagNumber(6)
  set expires($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasExpires() => $_has(5);
  @$pb.TagNumber(6)
  void clearExpires() => $_clearField(6);

  /// GitHub's time is known since this computer started; without it nothing new is confirmed
  @$pb.TagNumber(7)
  $core.bool get reference => $_getBF(6);
  @$pb.TagNumber(7)
  set reference($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasReference() => $_has(6);
  @$pb.TagNumber(7)
  void clearReference() => $_clearField(7);

  /// the check against GitHub: the last good one and the last try (Unix seconds, 0: never), the failures in a row
  @$pb.TagNumber(8)
  $fixnum.Int64 get lastOk => $_getI64(7);
  @$pb.TagNumber(8)
  set lastOk($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasLastOk() => $_has(7);
  @$pb.TagNumber(8)
  void clearLastOk() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get lastTry => $_getI64(8);
  @$pb.TagNumber(9)
  set lastTry($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasLastTry() => $_has(8);
  @$pb.TagNumber(9)
  void clearLastTry() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.int get failures => $_getIZ(9);
  @$pb.TagNumber(10)
  set failures($core.int value) => $_setSignedInt32(9, value);
  @$pb.TagNumber(10)
  $core.bool hasFailures() => $_has(9);
  @$pb.TagNumber(10)
  void clearFailures() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.bool get checking => $_getBF(10);
  @$pb.TagNumber(11)
  set checking($core.bool value) => $_setBool(10, value);
  @$pb.TagNumber(11)
  $core.bool hasChecking() => $_has(10);
  @$pb.TagNumber(11)
  void clearChecking() => $_clearField(11);

  /// no core of the caller's runs: a check waits for a connection
  @$pb.TagNumber(12)
  $core.bool get waiting => $_getBF(11);
  @$pb.TagNumber(12)
  set waiting($core.bool value) => $_setBool(11, value);
  @$pb.TagNumber(12)
  $core.bool hasWaiting() => $_has(11);
  @$pb.TagNumber(12)
  void clearWaiting() => $_clearField(12);

  @$pb.TagNumber(13)
  $pb.PbList<RuleAlarm> get alarms => $_getList(12);
}

/// What the user must see (libcore/nikorules' Alarm): a code (node-serves-old-lists, could-not-verify, lists-ci, expired,
/// snapshot-in-use, manifest-refused, file-refused), the node it is about ("" for the lists), a line for the log.
class RuleAlarm extends $pb.GeneratedMessage {
  factory RuleAlarm({
    $core.String? code,
    $core.String? nodeId,
    $core.String? detail,
  }) {
    final result = RuleAlarm._();
    if (code != null) result.code = code;
    if (nodeId != null) result.nodeId = nodeId;
    if (detail != null) result.detail = detail;
    return result;
  }

  RuleAlarm._();

  factory RuleAlarm.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleAlarm()..mergeFromBuffer(data, registry);
  factory RuleAlarm.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleAlarm()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuleAlarm',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RuleAlarm.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'code')
    ..aOS(2, _omitFieldNames ? '' : 'nodeId')
    ..aOS(3, _omitFieldNames ? '' : 'detail')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleAlarm clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleAlarm copyWith(void Function(RuleAlarm) updates) =>
      super.copyWith((message) => updates(message as RuleAlarm)) as RuleAlarm;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuleAlarm() / RuleAlarm.new instead')
  static RuleAlarm create() => RuleAlarm._();
  static $pb.GeneratedMessage $_createMessage() => RuleAlarm._();
  @$core.override
  RuleAlarm createEmptyInstance() => RuleAlarm._();
  @$core.pragma('dart2js:noInline')
  static RuleAlarm getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuleAlarm>(RuleAlarm.$_createMessage);
  static RuleAlarm? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get code => $_getSZ(0);
  @$pb.TagNumber(1)
  set code($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearCode() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get nodeId => $_getSZ(1);
  @$pb.TagNumber(2)
  set nodeId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNodeId() => $_has(1);
  @$pb.TagNumber(2)
  void clearNodeId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get detail => $_getSZ(2);
  @$pb.TagNumber(3)
  set detail($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDetail() => $_has(2);
  @$pb.TagNumber(3)
  void clearDetail() => $_clearField(3);
}

/// The rules an update of a node's subscription brought new or changed, in force at once (rules-v1 §6.3).
class NodeRulesNews extends $pb.GeneratedMessage {
  factory NodeRulesNews({
    $fixnum.Int64? id,
    $fixnum.Int64? at,
    $core.Iterable<NodeRule>? rules,
    $core.bool? direct,
  }) {
    final result = NodeRulesNews._();
    if (id != null) result.id = id;
    if (at != null) result.at = at;
    if (rules != null) result.rules.addAll(rules);
    if (direct != null) result.direct = direct;
    return result;
  }

  NodeRulesNews._();

  factory NodeRulesNews.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeRulesNews()..mergeFromBuffer(data, registry);
  factory NodeRulesNews.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      NodeRulesNews()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NodeRulesNews',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: NodeRulesNews.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'at')
    ..pPM<NodeRule>(3, _omitFieldNames ? '' : 'rules',
        subBuilder: NodeRule.$_createMessage)
    ..aOB(4, _omitFieldNames ? '' : 'direct')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeRulesNews clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NodeRulesNews copyWith(void Function(NodeRulesNews) updates) =>
      super.copyWith((message) => updates(message as NodeRulesNews))
          as NodeRulesNews;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use NodeRulesNews() / NodeRulesNews.new instead')
  static NodeRulesNews create() => NodeRulesNews._();
  static $pb.GeneratedMessage $_createMessage() => NodeRulesNews._();
  @$core.override
  NodeRulesNews createEmptyInstance() => NodeRulesNews._();
  @$core.pragma('dart2js:noInline')
  static NodeRulesNews getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NodeRulesNews>(
          NodeRulesNews.$_createMessage);
  static NodeRulesNews? _defaultInstance;

  /// grows with each: what a window has shown it does not show again
  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  /// when (Unix seconds)
  @$pb.TagNumber(2)
  $fixnum.Int64 get at => $_getI64(1);
  @$pb.TagNumber(2)
  set at($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAt() => $_has(1);
  @$pb.TagNumber(2)
  void clearAt() => $_clearField(2);

  /// the new ones, those that let a set go past the node (direct) first
  @$pb.TagNumber(3)
  $pb.PbList<NodeRule> get rules => $_getList(2);

  /// one of them is direct: the set's services see the user's own address
  @$pb.TagNumber(4)
  $core.bool get direct => $_getBF(3);
  @$pb.TagNumber(4)
  set direct($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDirect() => $_has(3);
  @$pb.TagNumber(4)
  void clearDirect() => $_clearField(4);
}

class ImportRequest extends $pb.GeneratedMessage {
  factory ImportRequest({
    ImportInput? input,
    $fixnum.Int64? groupId,
    $core.String? pin,
  }) {
    final result = ImportRequest._();
    if (input != null) result.input = input;
    if (groupId != null) result.groupId = groupId;
    if (pin != null) result.pin = pin;
    return result;
  }

  ImportRequest._();

  factory ImportRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ImportRequest()..mergeFromBuffer(data, registry);
  factory ImportRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ImportRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ImportRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ImportRequest.$_createMessage)
    ..aOM<ImportInput>(1, _omitFieldNames ? '' : 'input',
        subBuilder: ImportInput.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'groupId')
    ..aOS(3, _omitFieldNames ? '' : 'pin')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ImportRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ImportRequest copyWith(void Function(ImportRequest) updates) =>
      super.copyWith((message) => updates(message as ImportRequest))
          as ImportRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ImportRequest() / ImportRequest.new instead')
  static ImportRequest create() => ImportRequest._();
  static $pb.GeneratedMessage $_createMessage() => ImportRequest._();
  @$core.override
  ImportRequest createEmptyInstance() => ImportRequest._();
  @$core.pragma('dart2js:noInline')
  static ImportRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ImportRequest>(
          ImportRequest.$_createMessage);
  static ImportRequest? _defaultInstance;

  @$pb.TagNumber(1)
  ImportInput get input => $_getN(0);
  @$pb.TagNumber(1)
  set input(ImportInput value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasInput() => $_has(0);
  @$pb.TagNumber(1)
  void clearInput() => $_clearField(1);
  @$pb.TagNumber(1)
  ImportInput ensureInput() => $_ensure(0);

  /// the group the profiles go into; 0: the ungrouped one
  @$pb.TagNumber(2)
  $fixnum.Int64 get groupId => $_getI64(1);
  @$pb.TagNumber(2)
  set groupId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  /// an invite's PIN, 6 digits (TaskProgress.pin asked for it)
  @$pb.TagNumber(3)
  $core.String get pin => $_getSZ(2);
  @$pb.TagNumber(3)
  set pin($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPin() => $_has(2);
  @$pb.TagNumber(3)
  void clearPin() => $_clearField(3);
}

/// A route rule (RuleEntity): what it matches, all its fields together, and where that goes. The lists are text as
/// the app's editor takes them: items by lines or commas. Domains: "full:", "domain:", "regexp:", "keyword:" or a
/// suffix; "srs:https://…" a rule-set the daemon downloads, "rule-set:https://…" one the core fetches as it starts.
class Rule extends $pb.GeneratedMessage {
  factory Rule({
    $fixnum.Int64? id,
    $core.String? name,
    $fixnum.Int64? order,
    $core.bool? enabled,
    $core.String? domains,
    $core.String? ip,
    $core.String? port,
    $core.String? sourcePort,
    $core.String? network,
    $core.String? source,
    $core.String? protocol,
    $fixnum.Int64? outbound,
    $core.Iterable<$core.String>? programs,
    $core.bool? dpiBypass,
    $core.String? config,
    $core.int? packages,
  }) {
    final result = Rule._();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (order != null) result.order = order;
    if (enabled != null) result.enabled = enabled;
    if (domains != null) result.domains = domains;
    if (ip != null) result.ip = ip;
    if (port != null) result.port = port;
    if (sourcePort != null) result.sourcePort = sourcePort;
    if (network != null) result.network = network;
    if (source != null) result.source = source;
    if (protocol != null) result.protocol = protocol;
    if (outbound != null) result.outbound = outbound;
    if (programs != null) result.programs.addAll(programs);
    if (dpiBypass != null) result.dpiBypass = dpiBypass;
    if (config != null) result.config = config;
    if (packages != null) result.packages = packages;
    return result;
  }

  Rule._();

  factory Rule.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Rule()..mergeFromBuffer(data, registry);
  factory Rule.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Rule()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Rule',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: Rule.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aInt64(3, _omitFieldNames ? '' : 'order')
    ..aOB(4, _omitFieldNames ? '' : 'enabled')
    ..aOS(5, _omitFieldNames ? '' : 'domains')
    ..aOS(6, _omitFieldNames ? '' : 'ip')
    ..aOS(7, _omitFieldNames ? '' : 'port')
    ..aOS(8, _omitFieldNames ? '' : 'sourcePort')
    ..aOS(9, _omitFieldNames ? '' : 'network')
    ..aOS(10, _omitFieldNames ? '' : 'source')
    ..aOS(11, _omitFieldNames ? '' : 'protocol')
    ..aInt64(12, _omitFieldNames ? '' : 'outbound')
    ..pPS(13, _omitFieldNames ? '' : 'programs')
    ..aOB(14, _omitFieldNames ? '' : 'dpiBypass')
    ..aOS(15, _omitFieldNames ? '' : 'config')
    ..aI(16, _omitFieldNames ? '' : 'packages')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Rule clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Rule copyWith(void Function(Rule) updates) =>
      super.copyWith((message) => updates(message as Rule)) as Rule;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Rule() / Rule.new instead')
  static Rule create() => Rule._();
  static $pb.GeneratedMessage $_createMessage() => Rule._();
  @$core.override
  Rule createEmptyInstance() => Rule._();
  @$core.pragma('dart2js:noInline')
  static Rule getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Rule>(Rule.$_createMessage);
  static Rule? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get id => $_getI64(0);
  @$pb.TagNumber(1)
  set id($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  /// its place: the build takes the rules by it (read only: MoveRules)
  @$pb.TagNumber(3)
  $fixnum.Int64 get order => $_getI64(2);
  @$pb.TagNumber(3)
  set order($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOrder() => $_has(2);
  @$pb.TagNumber(3)
  void clearOrder() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get enabled => $_getBF(3);
  @$pb.TagNumber(4)
  set enabled($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEnabled() => $_has(3);
  @$pb.TagNumber(4)
  void clearEnabled() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get domains => $_getSZ(4);
  @$pb.TagNumber(5)
  set domains($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDomains() => $_has(4);
  @$pb.TagNumber(5)
  void clearDomains() => $_clearField(5);

  /// addresses and subnets; "geoip:private" the private ones
  @$pb.TagNumber(6)
  $core.String get ip => $_getSZ(5);
  @$pb.TagNumber(6)
  set ip($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasIp() => $_has(5);
  @$pb.TagNumber(6)
  void clearIp() => $_clearField(6);

  /// ports and ranges ("8000:9000")
  @$pb.TagNumber(7)
  $core.String get port => $_getSZ(6);
  @$pb.TagNumber(7)
  set port($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasPort() => $_has(6);
  @$pb.TagNumber(7)
  void clearPort() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get sourcePort => $_getSZ(7);
  @$pb.TagNumber(8)
  set sourcePort($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasSourcePort() => $_has(7);
  @$pb.TagNumber(8)
  void clearSourcePort() => $_clearField(8);

  /// "", tcp or udp
  @$pb.TagNumber(9)
  $core.String get network => $_getSZ(8);
  @$pb.TagNumber(9)
  set network($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasNetwork() => $_has(8);
  @$pb.TagNumber(9)
  void clearNetwork() => $_clearField(9);

  /// the source's subnets
  @$pb.TagNumber(10)
  $core.String get source => $_getSZ(9);
  @$pb.TagNumber(10)
  set source($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasSource() => $_has(9);
  @$pb.TagNumber(10)
  void clearSource() => $_clearField(10);

  /// sniffed protocols: tls, http, quic, bittorrent…
  @$pb.TagNumber(11)
  $core.String get protocol => $_getSZ(10);
  @$pb.TagNumber(11)
  set protocol($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasProtocol() => $_has(10);
  @$pb.TagNumber(11)
  void clearProtocol() => $_clearField(11);

  /// 0 the proxy, -1 directly (bypass), -2 blocked, else a profile's id
  @$pb.TagNumber(12)
  $fixnum.Int64 get outbound => $_getI64(11);
  @$pb.TagNumber(12)
  set outbound($fixnum.Int64 value) => $_setInt64(11, value);
  @$pb.TagNumber(12)
  $core.bool hasOutbound() => $_has(11);
  @$pb.TagNumber(12)
  void clearOutbound() => $_clearField(12);

  /// a computer's programs (D-RULES-02): a process's name ("firefox.exe") or its full path
  @$pb.TagNumber(13)
  $pb.PbList<$core.String> get programs => $_getList(12);

  /// «Обход DPI»: the strategy of dpi_direct on this rule where it goes directly
  @$pb.TagNumber(14)
  $core.bool get dpiBypass => $_getBF(13);
  @$pb.TagNumber(14)
  set dpiBypass($core.bool value) => $_setBool(13, value);
  @$pb.TagNumber(14)
  $core.bool hasDpiBypass() => $_has(13);
  @$pb.TagNumber(14)
  void clearDpiBypass() => $_clearField(14);

  /// the rule's own JSON, merged over it: an object, or none
  @$pb.TagNumber(15)
  $core.String get config => $_getSZ(14);
  @$pb.TagNumber(15)
  set config($core.String value) => $_setString(14, value);
  @$pb.TagNumber(15)
  $core.bool hasConfig() => $_has(14);
  @$pb.TagNumber(15)
  void clearConfig() => $_clearField(15);

  /// how many of the phone's apps it names (read only): a computer leaves such a rule out where it has no programs
  @$pb.TagNumber(16)
  $core.int get packages => $_getIZ(15);
  @$pb.TagNumber(16)
  set packages($core.int value) => $_setSignedInt32(15, value);
  @$pb.TagNumber(16)
  $core.bool hasPackages() => $_has(15);
  @$pb.TagNumber(16)
  void clearPackages() => $_clearField(16);
}

class RuleList extends $pb.GeneratedMessage {
  factory RuleList({
    $core.Iterable<Rule>? rules,
  }) {
    final result = RuleList._();
    if (rules != null) result.rules.addAll(rules);
    return result;
  }

  RuleList._();

  factory RuleList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleList()..mergeFromBuffer(data, registry);
  factory RuleList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleList()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuleList',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RuleList.$_createMessage)
    ..pPM<Rule>(1, _omitFieldNames ? '' : 'rules',
        subBuilder: Rule.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleList copyWith(void Function(RuleList) updates) =>
      super.copyWith((message) => updates(message as RuleList)) as RuleList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuleList() / RuleList.new instead')
  static RuleList create() => RuleList._();
  static $pb.GeneratedMessage $_createMessage() => RuleList._();
  @$core.override
  RuleList createEmptyInstance() => RuleList._();
  @$core.pragma('dart2js:noInline')
  static RuleList getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuleList>(RuleList.$_createMessage);
  static RuleList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Rule> get rules => $_getList(0);
}

class RuleIds extends $pb.GeneratedMessage {
  factory RuleIds({
    $core.Iterable<$fixnum.Int64>? ids,
  }) {
    final result = RuleIds._();
    if (ids != null) result.ids.addAll(ids);
    return result;
  }

  RuleIds._();

  factory RuleIds.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleIds()..mergeFromBuffer(data, registry);
  factory RuleIds.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleIds()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuleIds',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RuleIds.$_createMessage)
    ..p<$fixnum.Int64>(1, _omitFieldNames ? '' : 'ids', $pb.PbFieldType.K6)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleIds clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleIds copyWith(void Function(RuleIds) updates) =>
      super.copyWith((message) => updates(message as RuleIds)) as RuleIds;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuleIds() / RuleIds.new instead')
  static RuleIds create() => RuleIds._();
  static $pb.GeneratedMessage $_createMessage() => RuleIds._();
  @$core.override
  RuleIds createEmptyInstance() => RuleIds._();
  @$core.pragma('dart2js:noInline')
  static RuleIds getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuleIds>(RuleIds.$_createMessage);
  static RuleIds? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$fixnum.Int64> get ids => $_getList(0);
}

class MoveRulesRequest extends $pb.GeneratedMessage {
  factory MoveRulesRequest({
    $core.Iterable<$fixnum.Int64>? ids,
    $fixnum.Int64? before,
  }) {
    final result = MoveRulesRequest._();
    if (ids != null) result.ids.addAll(ids);
    if (before != null) result.before = before;
    return result;
  }

  MoveRulesRequest._();

  factory MoveRulesRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MoveRulesRequest()..mergeFromBuffer(data, registry);
  factory MoveRulesRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MoveRulesRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MoveRulesRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: MoveRulesRequest.$_createMessage)
    ..p<$fixnum.Int64>(1, _omitFieldNames ? '' : 'ids', $pb.PbFieldType.K6)
    ..aInt64(2, _omitFieldNames ? '' : 'before')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MoveRulesRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MoveRulesRequest copyWith(void Function(MoveRulesRequest) updates) =>
      super.copyWith((message) => updates(message as MoveRulesRequest))
          as MoveRulesRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MoveRulesRequest() / MoveRulesRequest.new instead')
  static MoveRulesRequest create() => MoveRulesRequest._();
  static $pb.GeneratedMessage $_createMessage() => MoveRulesRequest._();
  @$core.override
  MoveRulesRequest createEmptyInstance() => MoveRulesRequest._();
  @$core.pragma('dart2js:noInline')
  static MoveRulesRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MoveRulesRequest>(
          MoveRulesRequest.$_createMessage);
  static MoveRulesRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$fixnum.Int64> get ids => $_getList(0);

  /// the rule they go before; 0: at the end
  @$pb.TagNumber(2)
  $fixnum.Int64 get before => $_getI64(1);
  @$pb.TagNumber(2)
  set before($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBefore() => $_has(1);
  @$pb.TagNumber(2)
  void clearBefore() => $_clearField(2);
}

class PresetRequest extends $pb.GeneratedMessage {
  factory PresetRequest({
    PresetRequest_Preset? preset,
    $core.String? blockedName,
    $core.String? directName,
  }) {
    final result = PresetRequest._();
    if (preset != null) result.preset = preset;
    if (blockedName != null) result.blockedName = blockedName;
    if (directName != null) result.directName = directName;
    return result;
  }

  PresetRequest._();

  factory PresetRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PresetRequest()..mergeFromBuffer(data, registry);
  factory PresetRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PresetRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PresetRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: PresetRequest.$_createMessage)
    ..aE<PresetRequest_Preset>(1, _omitFieldNames ? '' : 'preset',
        enumValues: PresetRequest_Preset.values)
    ..aOS(2, _omitFieldNames ? '' : 'blockedName')
    ..aOS(3, _omitFieldNames ? '' : 'directName')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PresetRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PresetRequest copyWith(void Function(PresetRequest) updates) =>
      super.copyWith((message) => updates(message as PresetRequest))
          as PresetRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PresetRequest() / PresetRequest.new instead')
  static PresetRequest create() => PresetRequest._();
  static $pb.GeneratedMessage $_createMessage() => PresetRequest._();
  @$core.override
  PresetRequest createEmptyInstance() => PresetRequest._();
  @$core.pragma('dart2js:noInline')
  static PresetRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PresetRequest>(
          PresetRequest.$_createMessage);
  static PresetRequest? _defaultInstance;

  @$pb.TagNumber(1)
  PresetRequest_Preset get preset => $_getN(0);
  @$pb.TagNumber(1)
  set preset(PresetRequest_Preset value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasPreset() => $_has(0);
  @$pb.TagNumber(1)
  void clearPreset() => $_clearField(1);

  /// the rules' names, in the window's language: what is blocked, what goes directly; none for the app's English
  @$pb.TagNumber(2)
  $core.String get blockedName => $_getSZ(1);
  @$pb.TagNumber(2)
  set blockedName($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasBlockedName() => $_has(1);
  @$pb.TagNumber(2)
  void clearBlockedName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get directName => $_getSZ(2);
  @$pb.TagNumber(3)
  set directName($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDirectName() => $_has(2);
  @$pb.TagNumber(3)
  void clearDirectName() => $_clearField(3);
}

class PresetResult extends $pb.GeneratedMessage {
  factory PresetResult({
    $core.Iterable<Rule>? rules,
    $core.Iterable<$core.String>? ruleSets,
  }) {
    final result = PresetResult._();
    if (rules != null) result.rules.addAll(rules);
    if (ruleSets != null) result.ruleSets.addAll(ruleSets);
    return result;
  }

  PresetResult._();

  factory PresetResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PresetResult()..mergeFromBuffer(data, registry);
  factory PresetResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PresetResult()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PresetResult',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: PresetResult.$_createMessage)
    ..pPM<Rule>(1, _omitFieldNames ? '' : 'rules',
        subBuilder: Rule.$_createMessage)
    ..pPS(2, _omitFieldNames ? '' : 'ruleSets')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PresetResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PresetResult copyWith(void Function(PresetResult) updates) =>
      super.copyWith((message) => updates(message as PresetResult))
          as PresetResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PresetResult() / PresetResult.new instead')
  static PresetResult create() => PresetResult._();
  static $pb.GeneratedMessage $_createMessage() => PresetResult._();
  @$core.override
  PresetResult createEmptyInstance() => PresetResult._();
  @$core.pragma('dart2js:noInline')
  static PresetResult getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PresetResult>(
          PresetResult.$_createMessage);
  static PresetResult? _defaultInstance;

  /// the rules added, in their order
  @$pb.TagNumber(1)
  $pb.PbList<Rule> get rules => $_getList(0);

  /// their rule-sets, for UpdateRuleSets
  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get ruleSets => $_getList(1);
}

/// A rule-set the daemon downloads, as a rule names it.
class RuleSet extends $pb.GeneratedMessage {
  factory RuleSet({
    $core.String? item,
    $core.String? url,
    $core.bool? fetchable,
    $core.bool? enabled,
    $core.bool? downloaded,
    $fixnum.Int64? size,
    $fixnum.Int64? updated,
    $core.int? kinds,
    $core.String? error,
    $core.bool? updating,
    $core.bool? pending,
    $core.bool? waiting,
  }) {
    final result = RuleSet._();
    if (item != null) result.item = item;
    if (url != null) result.url = url;
    if (fetchable != null) result.fetchable = fetchable;
    if (enabled != null) result.enabled = enabled;
    if (downloaded != null) result.downloaded = downloaded;
    if (size != null) result.size = size;
    if (updated != null) result.updated = updated;
    if (kinds != null) result.kinds = kinds;
    if (error != null) result.error = error;
    if (updating != null) result.updating = updating;
    if (pending != null) result.pending = pending;
    if (waiting != null) result.waiting = waiting;
    return result;
  }

  RuleSet._();

  factory RuleSet.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleSet()..mergeFromBuffer(data, registry);
  factory RuleSet.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleSet()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuleSet',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RuleSet.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'item')
    ..aOS(2, _omitFieldNames ? '' : 'url')
    ..aOB(3, _omitFieldNames ? '' : 'fetchable')
    ..aOB(4, _omitFieldNames ? '' : 'enabled')
    ..aOB(5, _omitFieldNames ? '' : 'downloaded')
    ..aInt64(6, _omitFieldNames ? '' : 'size')
    ..aInt64(7, _omitFieldNames ? '' : 'updated')
    ..aI(8, _omitFieldNames ? '' : 'kinds')
    ..aOS(9, _omitFieldNames ? '' : 'error')
    ..aOB(10, _omitFieldNames ? '' : 'updating')
    ..aOB(11, _omitFieldNames ? '' : 'pending')
    ..aOB(12, _omitFieldNames ? '' : 'waiting')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleSet clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleSet copyWith(void Function(RuleSet) updates) =>
      super.copyWith((message) => updates(message as RuleSet)) as RuleSet;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuleSet() / RuleSet.new instead')
  static RuleSet create() => RuleSet._();
  static $pb.GeneratedMessage $_createMessage() => RuleSet._();
  @$core.override
  RuleSet createEmptyInstance() => RuleSet._();
  @$core.pragma('dart2js:noInline')
  static RuleSet getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RuleSet>(RuleSet.$_createMessage);
  static RuleSet? _defaultInstance;

  /// as the rules have it: "srs:" or "rule-set:" and its address
  @$pb.TagNumber(1)
  $core.String get item => $_getSZ(0);
  @$pb.TagNumber(1)
  set item($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasItem() => $_has(0);
  @$pb.TagNumber(1)
  void clearItem() => $_clearField(1);

  /// its address; the window shows it to the user alone
  @$pb.TagNumber(2)
  $core.String get url => $_getSZ(1);
  @$pb.TagNumber(2)
  set url($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUrl() => $_has(1);
  @$pb.TagNumber(2)
  void clearUrl() => $_clearField(2);

  /// fetched over https: a list in the clear is never fetched
  @$pb.TagNumber(3)
  $core.bool get fetchable => $_getBF(2);
  @$pb.TagNumber(3)
  set fetchable($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasFetchable() => $_has(2);
  @$pb.TagNumber(3)
  void clearFetchable() => $_clearField(3);

  /// named by a rule that is on
  @$pb.TagNumber(4)
  $core.bool get enabled => $_getBF(3);
  @$pb.TagNumber(4)
  set enabled($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEnabled() => $_has(3);
  @$pb.TagNumber(4)
  void clearEnabled() => $_clearField(4);

  /// its file is here: the build takes it
  @$pb.TagNumber(5)
  $core.bool get downloaded => $_getBF(4);
  @$pb.TagNumber(5)
  set downloaded($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDownloaded() => $_has(4);
  @$pb.TagNumber(5)
  void clearDownloaded() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get size => $_getI64(5);
  @$pb.TagNumber(6)
  set size($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSize() => $_has(5);
  @$pb.TagNumber(6)
  void clearSize() => $_clearField(6);

  /// when its file was fetched, Unix seconds; 0: never
  @$pb.TagNumber(7)
  $fixnum.Int64 get updated => $_getI64(6);
  @$pb.TagNumber(7)
  set updated($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasUpdated() => $_has(6);
  @$pb.TagNumber(7)
  void clearUpdated() => $_clearField(7);

  /// what it holds: 1 domains, 2 addresses, 3 both; 0 not known
  @$pb.TagNumber(8)
  $core.int get kinds => $_getIZ(7);
  @$pb.TagNumber(8)
  set kinds($core.int value) => $_setSignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasKinds() => $_has(7);
  @$pb.TagNumber(8)
  void clearKinds() => $_clearField(8);

  /// its last download's error, since the daemon started; "" for none
  @$pb.TagNumber(9)
  $core.String get error => $_getSZ(8);
  @$pb.TagNumber(9)
  set error($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasError() => $_has(8);
  @$pb.TagNumber(9)
  void clearError() => $_clearField(9);

  /// a download of it runs now
  @$pb.TagNumber(10)
  $core.bool get updating => $_getBF(9);
  @$pb.TagNumber(10)
  set updating($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasUpdating() => $_has(9);
  @$pb.TagNumber(10)
  void clearUpdating() => $_clearField(10);

  /// a newer version is here that the running core does not take yet: one a DNS rule can not take (a rule of subnets
  /// with no domain, or by query type) of a set the running config may have in a DNS rule, kept beside its file until
  /// the next Connect, which builds with the set in no DNS rule and then puts the newer version in place. The window
  /// says it applies at the next connection; the other fields are of the file in use
  @$pb.TagNumber(11)
  $core.bool get pending => $_getBF(10);
  @$pb.TagNumber(11)
  set pending($core.bool value) => $_setBool(10, value);
  @$pb.TagNumber(11)
  $core.bool hasPending() => $_has(10);
  @$pb.TagNumber(11)
  void clearPending() => $_clearField(11);

  /// an enabled rule's list that is not here and is not fetched now: the daemon downloads lists through its user's
  /// own running core alone, and none runs (or another user's does); it is fetched once that user connects. The window
  /// says it waits for a connection
  @$pb.TagNumber(12)
  $core.bool get waiting => $_getBF(11);
  @$pb.TagNumber(12)
  set waiting($core.bool value) => $_setBool(11, value);
  @$pb.TagNumber(12)
  $core.bool hasWaiting() => $_has(11);
  @$pb.TagNumber(12)
  void clearWaiting() => $_clearField(12);
}

class RuleSetList extends $pb.GeneratedMessage {
  factory RuleSetList({
    $core.Iterable<RuleSet>? ruleSets,
    $core.int? updateHours,
  }) {
    final result = RuleSetList._();
    if (ruleSets != null) result.ruleSets.addAll(ruleSets);
    if (updateHours != null) result.updateHours = updateHours;
    return result;
  }

  RuleSetList._();

  factory RuleSetList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleSetList()..mergeFromBuffer(data, registry);
  factory RuleSetList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleSetList()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuleSetList',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RuleSetList.$_createMessage)
    ..pPM<RuleSet>(1, _omitFieldNames ? '' : 'ruleSets',
        subBuilder: RuleSet.$_createMessage)
    ..aI(2, _omitFieldNames ? '' : 'updateHours')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleSetList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleSetList copyWith(void Function(RuleSetList) updates) =>
      super.copyWith((message) => updates(message as RuleSetList))
          as RuleSetList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuleSetList() / RuleSetList.new instead')
  static RuleSetList create() => RuleSetList._();
  static $pb.GeneratedMessage $_createMessage() => RuleSetList._();
  @$core.override
  RuleSetList createEmptyInstance() => RuleSetList._();
  @$core.pragma('dart2js:noInline')
  static RuleSetList getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RuleSetList>(
          RuleSetList.$_createMessage);
  static RuleSetList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<RuleSet> get ruleSets => $_getList(0);

  /// the interval of the updates (Settings.rule_set_update_hours)
  @$pb.TagNumber(2)
  $core.int get updateHours => $_getIZ(1);
  @$pb.TagNumber(2)
  set updateHours($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUpdateHours() => $_has(1);
  @$pb.TagNumber(2)
  void clearUpdateHours() => $_clearField(2);
}

class RuleSetRequest extends $pb.GeneratedMessage {
  factory RuleSetRequest({
    $core.Iterable<$core.String>? items,
    $core.bool? force,
  }) {
    final result = RuleSetRequest._();
    if (items != null) result.items.addAll(items);
    if (force != null) result.force = force;
    return result;
  }

  RuleSetRequest._();

  factory RuleSetRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleSetRequest()..mergeFromBuffer(data, registry);
  factory RuleSetRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      RuleSetRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RuleSetRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: RuleSetRequest.$_createMessage)
    ..pPS(1, _omitFieldNames ? '' : 'items')
    ..aOB(2, _omitFieldNames ? '' : 'force')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleSetRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RuleSetRequest copyWith(void Function(RuleSetRequest) updates) =>
      super.copyWith((message) => updates(message as RuleSetRequest))
          as RuleSetRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use RuleSetRequest() / RuleSetRequest.new instead')
  static RuleSetRequest create() => RuleSetRequest._();
  static $pb.GeneratedMessage $_createMessage() => RuleSetRequest._();
  @$core.override
  RuleSetRequest createEmptyInstance() => RuleSetRequest._();
  @$core.pragma('dart2js:noInline')
  static RuleSetRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<RuleSetRequest>(
          RuleSetRequest.$_createMessage);
  static RuleSetRequest? _defaultInstance;

  /// the items to download; none: those of the enabled rules
  @$pb.TagNumber(1)
  $pb.PbList<$core.String> get items => $_getList(0);

  /// fetched even where its file is newer than the interval
  @$pb.TagNumber(2)
  $core.bool get force => $_getBF(1);
  @$pb.TagNumber(2)
  set force($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasForce() => $_has(1);
  @$pb.TagNumber(2)
  void clearForce() => $_clearField(2);
}

class ConnectionTest extends $pb.GeneratedMessage {
  factory ConnectionTest({
    $core.int? pingMs,
  }) {
    final result = ConnectionTest._();
    if (pingMs != null) result.pingMs = pingMs;
    return result;
  }

  ConnectionTest._();

  factory ConnectionTest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConnectionTest()..mergeFromBuffer(data, registry);
  factory ConnectionTest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ConnectionTest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConnectionTest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ConnectionTest.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'pingMs', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConnectionTest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConnectionTest copyWith(void Function(ConnectionTest) updates) =>
      super.copyWith((message) => updates(message as ConnectionTest))
          as ConnectionTest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ConnectionTest() / ConnectionTest.new instead')
  static ConnectionTest create() => ConnectionTest._();
  static $pb.GeneratedMessage $_createMessage() => ConnectionTest._();
  @$core.override
  ConnectionTest createEmptyInstance() => ConnectionTest._();
  @$core.pragma('dart2js:noInline')
  static ConnectionTest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConnectionTest>(
          ConnectionTest.$_createMessage);
  static ConnectionTest? _defaultInstance;

  /// the second request's time, from its request sent to the answer's first byte
  @$pb.TagNumber(1)
  $core.int get pingMs => $_getIZ(0);
  @$pb.TagNumber(1)
  set pingMs($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPingMs() => $_has(0);
  @$pb.TagNumber(1)
  void clearPingMs() => $_clearField(1);
}

class ExitAddressRequest extends $pb.GeneratedMessage {
  factory ExitAddressRequest({
    $core.String? provider,
  }) {
    final result = ExitAddressRequest._();
    if (provider != null) result.provider = provider;
    return result;
  }

  ExitAddressRequest._();

  factory ExitAddressRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExitAddressRequest()..mergeFromBuffer(data, registry);
  factory ExitAddressRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExitAddressRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExitAddressRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ExitAddressRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'provider')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExitAddressRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExitAddressRequest copyWith(void Function(ExitAddressRequest) updates) =>
      super.copyWith((message) => updates(message as ExitAddressRequest))
          as ExitAddressRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExitAddressRequest() / ExitAddressRequest.new instead')
  static ExitAddressRequest create() => ExitAddressRequest._();
  static $pb.GeneratedMessage $_createMessage() => ExitAddressRequest._();
  @$core.override
  ExitAddressRequest createEmptyInstance() => ExitAddressRequest._();
  @$core.pragma('dart2js:noInline')
  static ExitAddressRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExitAddressRequest>(
          ExitAddressRequest.$_createMessage);
  static ExitAddressRequest? _defaultInstance;

  /// the lookup service: cloudflare, ipinfo, ipwho or ipapi-co (libcore/exitlookup)
  @$pb.TagNumber(1)
  $core.String get provider => $_getSZ(0);
  @$pb.TagNumber(1)
  set provider($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasProvider() => $_has(0);
  @$pb.TagNumber(1)
  void clearProvider() => $_clearField(1);
}

class ExitAddressReply extends $pb.GeneratedMessage {
  factory ExitAddressReply({
    $core.String? provider,
    $core.String? ip,
    $core.String? countryCode,
    $core.String? country,
    $core.String? city,
  }) {
    final result = ExitAddressReply._();
    if (provider != null) result.provider = provider;
    if (ip != null) result.ip = ip;
    if (countryCode != null) result.countryCode = countryCode;
    if (country != null) result.country = country;
    if (city != null) result.city = city;
    return result;
  }

  ExitAddressReply._();

  factory ExitAddressReply.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExitAddressReply()..mergeFromBuffer(data, registry);
  factory ExitAddressReply.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ExitAddressReply()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExitAddressReply',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'niko.v1'),
      createEmptyInstance: ExitAddressReply.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'provider')
    ..aOS(2, _omitFieldNames ? '' : 'ip')
    ..aOS(3, _omitFieldNames ? '' : 'countryCode')
    ..aOS(4, _omitFieldNames ? '' : 'country')
    ..aOS(5, _omitFieldNames ? '' : 'city')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExitAddressReply clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExitAddressReply copyWith(void Function(ExitAddressReply) updates) =>
      super.copyWith((message) => updates(message as ExitAddressReply))
          as ExitAddressReply;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use ExitAddressReply() / ExitAddressReply.new instead')
  static ExitAddressReply create() => ExitAddressReply._();
  static $pb.GeneratedMessage $_createMessage() => ExitAddressReply._();
  @$core.override
  ExitAddressReply createEmptyInstance() => ExitAddressReply._();
  @$core.pragma('dart2js:noInline')
  static ExitAddressReply getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExitAddressReply>(
          ExitAddressReply.$_createMessage);
  static ExitAddressReply? _defaultInstance;

  /// the service that answered
  @$pb.TagNumber(1)
  $core.String get provider => $_getSZ(0);
  @$pb.TagNumber(1)
  set provider($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasProvider() => $_has(0);
  @$pb.TagNumber(1)
  void clearProvider() => $_clearField(1);

  /// the address it saw the connection come from (an IPv4-mapped one given as IPv4)
  @$pb.TagNumber(2)
  $core.String get ip => $_getSZ(1);
  @$pb.TagNumber(2)
  set ip($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasIp() => $_has(1);
  @$pb.TagNumber(2)
  void clearIp() => $_clearField(2);

  /// ISO 3166-1 alpha-2, upper case; empty where the service named none
  @$pb.TagNumber(3)
  $core.String get countryCode => $_getSZ(2);
  @$pb.TagNumber(3)
  set countryCode($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCountryCode() => $_has(2);
  @$pb.TagNumber(3)
  void clearCountryCode() => $_clearField(3);

  /// the country's name, as the service gives it (cloudflare and ipinfo give only the code)
  @$pb.TagNumber(4)
  $core.String get country => $_getSZ(3);
  @$pb.TagNumber(4)
  set country($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCountry() => $_has(3);
  @$pb.TagNumber(4)
  void clearCountry() => $_clearField(4);

  /// the city, where the service names one
  @$pb.TagNumber(5)
  $core.String get city => $_getSZ(4);
  @$pb.TagNumber(5)
  set city($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCity() => $_has(4);
  @$pb.TagNumber(5)
  void clearCity() => $_clearField(5);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
