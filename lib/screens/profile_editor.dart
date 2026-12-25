import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart' show GrpcError;

import '../daemon/daemon.dart';
import '../l10n/strings.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/controls.dart';
import '../ui/fields.dart';
import '../ui/icons.dart';
import '../ui/list.dart';
import 'nodes_screen.dart' show typeLabel;
import 'profile_picker.dart';

/// A type of profile as the editor knows it: its name in the daemon's store (the app's TypeMap: VLESS is VMess's bean
/// with alterId -1), its label, and whether the window has a form of its fields; the others are edited as JSON.
class ProfileKind {
  const ProfileKind(this.type, this.label, {this.vless = false, this.form = true, this.chains = false});

  final String type;
  final String label;
  final bool vless;
  final bool form;

  /// Of the daemons that have chains alone (ProfilesFeed.chainsApi).
  final bool chains;

  String title(NikoStrings strings) => type == 'chain' ? strings.profileChain : label;

  /// What a new profile's bean starts as: what makes it of this kind; the daemon gives the rest their defaults.
  Map<String, Object?> get seed => {if (vless) 'alterId': -1, if (type == 'hysteria') 'protocolVersion': 2};

  /// The kind of a profile: its type, VLESS told from VMess by its bean; a type the window has no form of under its
  /// own name.
  static ProfileKind of(String type, Map<String, Object?> bean) {
    if (type == 'vmess') return bean['alterId'] == -1 ? all[0] : all[1];
    return all.where((kind) => kind.type == type).firstOrNull ?? ProfileKind(type, type, form: false);
  }

  /// The kinds a new profile can be (nikofmt.NewBean's types, a plugin's and a custom config left out): those with a
  /// form first, as the phone's editors have them (ui/profile/ProfileSpecs.kt).
  static const all = [
    ProfileKind('vmess', 'VLESS', vless: true),
    ProfileKind('vmess', 'VMess'),
    ProfileKind('trojan', 'Trojan'),
    ProfileKind('ss', 'Shadowsocks'),
    ProfileKind('hysteria', 'Hysteria2'),
    ProfileKind('tuic', 'TUIC'),
    ProfileKind('wg', 'WireGuard'),
    ProfileKind('socks', 'SOCKS'),
    ProfileKind('http', 'HTTP'),
    ProfileKind('naive', 'naive'),
    ProfileKind('anytls', 'AnyTLS'),
    ProfileKind('shadowtls', 'ShadowTLS', chains: true),
    ProfileKind('chain', 'Chain', chains: true),
    ProfileKind('trojan-go', 'Trojan-Go'),
    ProfileKind('mieru', 'Mieru'),
    ProfileKind('ssh', 'SSH'),
  ];
}

/// A profile's bean as the editor changes it: its type and its fields as read, every one kept, those of the form set
/// one by one. The form writes through these alone (and a test against the real daemon fills a bean through them as
/// the form would): a text field the bean has not and that stays empty is left out, for the daemon's default; a number
/// left empty is too.
class ProfileBean {
  ProfileBean(this.type, [Map<String, Object?>? fields]) : fields = fields ?? {};

  /// A new profile's bean of [kind]: what makes it of that kind, nothing more.
  ProfileBean.of(ProfileKind kind) : type = kind.type, fields = kind.seed;

  /// The bean's type, as the daemon's store names it; empty for none chosen yet.
  final String type;
  Map<String, Object?> fields;

  /// A bean's JSON read as its fields; null where it is no JSON object.
  static Map<String, Object?>? decode(String text) {
    try {
      final value = jsonDecode(text);
      return value is Map ? {for (final MapEntry(:key, :value) in value.entries) '$key': value} : null;
    } on FormatException {
      return null;
    }
  }

  ProfileKind get kind => ProfileKind.of(type, fields);

  /// The form is there for the bean: a kind with one, and Hysteria of version 2 only (version 1's fields are others).
  bool get hasForm => kind.form && !(type == 'hysteria' && fields['protocolVersion'] == 1);

  /// The JSON the daemon is given.
  String get json => jsonEncode(fields);

  /// The JSON as the editor shows it: indented, a field a line.
  String get pretty => const JsonEncoder.withIndent('  ').convert(fields);

  /// Trojan-Go's layer of Shadowsocks is one field of its bean, `encryption`: "none" or "ss;METHOD:PASSWORD". The form
  /// has its parts under keys of their own, no fields of the bean.
  static const ssMethod = 'encryption.method', ssPassword = 'encryption.password';

  (String, String)? get _shadowsocks {
    if (fields['encryption'] case final String spec when type == 'trojan-go' && spec.trim().startsWith('ss;')) {
      final parts = spec.trim().substring(3);
      final colon = parts.indexOf(':');
      return colon < 0 ? (parts, '') : (parts.substring(0, colon), parts.substring(colon + 1));
    }
    return null;
  }

  bool get hasShadowsocks => _shadowsocks != null;

  void _setShadowsocks(String method, String password) => fields['encryption'] = 'ss;$method:$password';

  /// The layer that was turned off here, for a switch turned on again.
  (String, String)? _shadowsocksOff;

  /// The layer on, as it was before it was off, else with the method Trojan-Go takes for none named; or off.
  void setShadowsocks(bool on) {
    if (!on) {
      _shadowsocksOff = _shadowsocks ?? _shadowsocksOff;
      fields['encryption'] = 'none';
    } else if (!hasShadowsocks) {
      final (method, password) = _shadowsocksOff ?? ('AES-128-GCM', '');
      _setShadowsocks(method, password);
    }
  }

  String text(String key) => switch (key) {
    ssMethod => _shadowsocks?.$1 ?? '',
    ssPassword => _shadowsocks?.$2 ?? '',
    _ => switch (fields[key]) {
      null => '',
      final value => '$value',
    },
  };

  void setText(String key, String value) {
    if (key == ssMethod || key == ssPassword) {
      final (method, password) = _shadowsocks ?? ('', '');
      // a colon ends the method: one in it would move the rest into the password
      key == ssMethod ? _setShadowsocks(value.replaceAll(':', ''), password) : _setShadowsocks(method, value);
      return;
    }
    if (value.isEmpty && !fields.containsKey(key)) return;
    fields[key] = value;
  }

  void setNumber(String key, String value) {
    final number = int.tryParse(value);
    if (number == null) {
      fields.remove(key);
    } else {
      fields[key] = number;
    }
  }

  void setFlag(String key, bool on) => fields[key] = on;

  /// One of a choice's values (a string's or a number's).
  void choose(String key, Object value) => fields[key] = value;

  /// A chain's profiles, by their ids: the one this computer connects to first.
  List<int> get hops => [
    if (fields['proxies'] case final List<Object?> ids)
      for (final id in ids)
        if (id is int) id,
  ];

  set hops(List<int> ids) => fields['proxies'] = ids;

  /// mieru's choice [key] as the form's: a link has "MULTIPLEXING_HIGH" or "no-wait" where the form has "high" and
  /// "no_wait"; empty: mieru's own, which a link may name "MULTIPLEXING_DEFAULT".
  String mieru(String key) {
    final value = text(key).trim().replaceFirst(RegExp('^(MULTIPLEXING|HANDSHAKE)_'), '').toLowerCase().replaceAll('-', '_');
    return value == 'default' ? '' : value;
  }
}

/// What the editor opens: a stored profile ([id], its type and bean as NikoService.GetProfile gave them), or a new one
/// (id 0) for the group [groupId].
class ProfileDraft {
  const ProfileDraft({this.id = 0, this.groupId = 0, this.type = '', this.beanJson = ''});

  final int id;
  final int groupId;
  final String type;
  final String beanJson;

  bool get isNew => id == 0;
}

/// Профиль (D-PROFILE-01…03): a profile's bean edited by hand, a stored one or a new one of a type chosen first. The
/// common types have a form of the fields the phone shows; every type has its JSON, as the daemon keeps it, which a
/// switch turns to. Only fields the bean has are written: the daemon reads the bean strictly (nikofmt.DecodeBean) and
/// gives what is left out its defaults. Secrets are dots in the form. Nothing is written until Save, whose refusal is
/// said in the window's words with the daemon's sentence under it; Cancel leaves the profile as it was.
class ProfileEditor extends StatefulWidget {
  const ProfileEditor({
    super.key,
    required this.draft,
    required this.onSave,
    required this.onDone,
    this.chains = false,
    this.profiles,
  });

  final ProfileDraft draft;

  /// The daemon has chains and ShadowTLS; [profiles] are then those a chain is made of.
  final bool chains;
  final Future<List<(GroupRow, List<ProfileRow>)>> Function()? profiles;

  /// Saves the bean, as JSON, of its type (NikoService.SaveProfile); throws the daemon's refusal.
  final Future<void> Function(String type, String beanJson) onSave;

  /// The editor is done: saved, or cancelled with nothing written.
  final VoidCallback onDone;

  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  /// The bean as the form edits it; of no type while a new profile's is not chosen.
  ProfileBean _bean = ProfileBean('');

  /// The JSON is edited, as [_json] text, in place of the form.
  bool _raw = false;
  String _json = '';

  bool _saving = false;

  /// The profiles by their ids, for a chain's links; null: not read.
  Map<int, ProfileRow>? _known;
  bool _picking = false;

  /// The last refusal of Save: its gRPC code (null: not the daemon's answer) and sentence; null: none.
  (int?, String)? _failure;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    if (draft.isNew) return;
    final fields = ProfileBean.decode(draft.beanJson);
    _bean = ProfileBean(draft.type, fields);
    // a bean that does not read as an object (no daemon gives one) is shown as it came
    if (fields == null || !_bean.hasForm) {
      _raw = true;
      _json = fields == null ? draft.beanJson : _bean.pretty;
    }
    if (draft.type == 'chain') unawaited(_readKnown());
  }

  Future<void> _readKnown() async {
    try {
      final groups = await widget.profiles?.call();
      if (mounted && groups != null) {
        setState(() => _known = {for (final (_, rows) in groups) for (final p in rows) p.id: p});
      }
    } catch (_) {
      // the links go without their names
    }
  }

  static String _nameOf(ProfileRow p) => p.name.isEmpty ? p.address : p.name;

  /// Why the chain cannot be saved; empty: it can.
  String _chainProblem(NikoStrings s) => switch (_bean) {
    ProfileBean(type: 'chain', :final hops) when hops.length < 2 => s.chainNeeds,
    _ => '',
  };

  /// A chain's links in the order the traffic goes, each moved up or taken out, and one more added.
  List<Widget> _chain(NikoStrings s, NikoColors colors) {
    final hops = _bean.hops;
    return [
      ..._part(colors, null, [_field('name', s.profileName, mono: false)]),
      ..._part(colors, s.chainHops, [
        Text(s.chainSub, style: NikoType.bodySm.style(colors.ink2)),
        NikoGroup(
          rows: [
            for (final (i, id) in hops.indexed) _hop(s, colors, hops, i, _known?[id]),
            NikoLinkRow(title: s.chainAdd, divider: hops.isNotEmpty, onPressed: () => setState(() => _picking = true)),
          ],
        ),
        if (_chainProblem(s) case final problem when problem.isNotEmpty)
          Text(problem, style: NikoType.bodySm.style(colors.ink2)),
      ]),
    ];
  }

  Widget _hop(NikoStrings s, NikoColors colors, List<int> hops, int i, ProfileRow? row) {
    final gone = _known != null && row == null;
    final name = row != null ? _nameOf(row) : (gone ? s.pickGone : '#${hops[i]}');
    return _HopRow(
      key: ValueKey('hop-${hops[i]}'),
      title: '${i + 1}. $name',
      sub: row == null ? null : [typeLabel(row.type, s), if (row.address.isNotEmpty) row.address].join(' · '),
      danger: gone,
      divider: i > 0,
      actions: [
        if (i > 0)
          RotatedBox(
            quarterTurns: 3,
            child: NikoIconButton(
              icon: NikoIcons.chevronRight,
              label: s.chainUp(name),
              muted: true,
              small: true,
              onPressed: () => setState(() => _bean.hops = [...hops]..insert(i - 1, hops[i])..removeAt(i + 1)),
            ),
          ),
        NikoIconButton(
          icon: NikoIcons.close,
          label: s.chainRemove(name),
          muted: true,
          small: true,
          onPressed: () => setState(() => _bean.hops = [...hops]..removeAt(i)),
        ),
      ],
    );
  }

  /// Why the JSON cannot be saved, in the window's words; empty: it can. The parser's words alone, never the text.
  String _jsonProblem(NikoStrings strings) {
    try {
      return jsonDecode(_json) is Map ? '' : strings.profileJsonNotObject;
    } on FormatException catch (e) {
      return strings.profileJsonBad(e.message);
    }
  }

  void _pick(ProfileKind kind) => setState(() {
    _bean = ProfileBean.of(kind);
    _raw = !kind.form;
    _json = _bean.pretty;
    if (kind.type == 'chain') unawaited(_readKnown());
  });

  // the form's fields as JSON, or the JSON read back into the form (where it reads, and the bean has a form)
  void _setRaw(bool on) {
    if (on) {
      setState(() {
        _raw = true;
        _json = _bean.pretty;
      });
      return;
    }
    final fields = ProfileBean.decode(_json);
    if (fields == null) return;
    setState(() {
      _bean.fields = fields;
      _raw = !_bean.hasForm;
    });
  }

  Future<void> _save() async {
    final String json;
    if (_raw) {
      final fields = ProfileBean.decode(_json);
      if (fields == null) return;
      json = jsonEncode(fields);
    } else {
      json = _bean.json;
    }
    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      await widget.onSave(_bean.type, json);
      if (mounted) widget.onDone();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failure = (e is GrpcError ? e.code : null, e is StateError ? e.message : daemonError(e));
      });
    }
  }

  // the bean's fields as the form shows them, each change through the bean's own setters
  String _text(String key) => _bean.text(key);

  Widget _field(String key, String label, {bool mono = true, bool secret = false}) => NikoField(
    key: ValueKey('field-$key'),
    label: label,
    value: _text(key),
    input: secret ? FieldInput.secret : FieldInput.text,
    mono: mono,
    onChanged: (value) => setState(() => _bean.setText(key, value)),
  );

  Widget _number(String key, String label) => NikoField(
    key: ValueKey('field-$key'),
    label: label,
    value: _text(key),
    input: FieldInput.port,
    mono: true,
    onChanged: (value) => setState(() => _bean.setNumber(key, value)),
  );

  /// A field of several lines, not in dots: a key as it stands in its file.
  Widget _lines(String key, String label) => NikoField(
    key: ValueKey('field-$key'),
    label: label,
    value: _text(key),
    input: FieldInput.lines,
    lines: 4,
    mono: true,
    onChanged: (value) => setState(() => _bean.setText(key, value)),
  );

  Widget _switch(String key, String title, {bool divider = false}) => NikoSwitchRow(
    key: ValueKey('field-$key'),
    title: title,
    on: _bean.fields[key] == true,
    divider: divider,
    onChanged: (on) => setState(() => _bean.setFlag(key, on)),
  );

  /// One of a few values; [fallback] is shown where the bean has none: the daemon's default.
  Widget _choice<T extends Object>(
    String key,
    String title,
    List<(T, String)> choices,
    T fallback, {
    double cell = 104,
    bool divider = false,
    T? value,
  }) => NikoChoiceRow<T>(
    key: ValueKey('field-$key'),
    title: title,
    choices: choices,
    value: value ?? switch (_bean.fields[key]) {
      final T value => value,
      _ => fallback,
    },
    cell: cell,
    divider: divider,
    onChanged: (value) => setState(() => _bean.choose(key, value)),
  );

  /// A part of the form: its overline, its fields one under another, then its rows in a group.
  List<Widget> _part(NikoColors colors, String? overline, List<Widget> fields, [List<Widget> rows = const []]) => [
    const SizedBox(height: NikoSpace.s6),
    if (overline != null) ...[
      Semantics(header: true, child: Text(overline.toUpperCase(), style: NikoType.label.style(colors.ink2))),
      const SizedBox(height: NikoSpace.s3),
    ],
    for (final (i, field) in fields.indexed) ...[if (i > 0) const SizedBox(height: NikoSpace.s4), field],
    if (rows.isNotEmpty) ...[if (fields.isNotEmpty) const SizedBox(height: NikoSpace.s4), NikoGroup(rows: rows)],
  ];

  /// The form of the bean's fields, as the phone's editor of its type has them (ProfileSpecs.kt), the rarer ones left
  /// to the JSON.
  List<Widget> _form(NikoStrings s, NikoColors colors, ProfileKind kind) {
    final type = kind.type;
    if (type == 'chain') return _chain(s, colors);
    final top = _part(colors, null, [
      _field('name', s.profileName, mono: false),
      NikoFieldsRow(
        fields: [
          (_field('serverAddress', s.profileServer), false),
          // Hysteria's ports are a list and ranges (443,5000-6000); its serverPort is not read
          (type == 'hysteria' ? _field('serverPorts', s.profilePorts) : _number('serverPort', s.profilePort), true),
        ],
      ),
    ]);
    // SNI, ALPN, the fingerprint and «insecure»: the TLS of those that have them
    List<Widget> tls({
      bool alpn = false,
      bool fingerprint = false,
      bool insecure = true,
      List<Widget> more = const [],
    }) => _part(
      colors,
      'TLS',
      [
        _field('sni', 'SNI'),
        if (alpn) _field('alpn', 'ALPN'),
        if (fingerprint) _field('utlsFingerprint', s.profileFingerprint),
        ...more,
      ],
      [if (insecure) _switch('allowInsecure', s.profileInsecure)],
    );
    switch (type) {
      case 'vmess' || 'trojan' || 'http':
        // StandardV2RayBean's: VMess's «encryption» is its cipher, VLESS's its XTLS flow; TLS where security is "tls"
        // (REALITY with its key under it), as nikoconf's v2rayTLS reads it
        final network = _text('type').isEmpty ? 'tcp' : _text('type');
        final secured = switch (_bean.fields['security']) {
          final String security when security.isNotEmpty => security == 'tls',
          _ => type == 'trojan',
        };
        return [
          ...top,
          ..._part(
            colors,
            null,
            switch (type) {
              'trojan' => [_field('password', s.profilePassword, secret: true)],
              'http' => [_field('username', s.profileUser), _field('password', s.profilePassword, secret: true)],
              _ when kind.vless => [
                _field('uuid', 'UUID', secret: true),
                _field('vlessEncryption', s.profileVlessEncryption),
              ],
              _ => [_field('uuid', 'UUID', secret: true), _field('encryption', s.profileVmessEncryption)],
            },
            [
              if (kind.vless)
                _choice<String>(
                  'encryption',
                  'Flow',
                  [('', s.profileNone), ('xtls-rprx-vision', 'xtls-rprx-vision')],
                  '',
                  cell: 160,
                ),
            ],
          ),
          if (type != 'http')
            ..._part(colors, s.profileTransport, [
              _field('type', s.profileNetwork),
              if (const {'http', 'ws', 'httpupgrade', 'xhttp'}.contains(network)) _field('host', s.profileHost),
              if (const {'http', 'ws', 'grpc', 'httpupgrade', 'xhttp'}.contains(network))
                _field('path', network == 'grpc' ? s.profileGrpcService : s.profilePath),
              if (network == 'xhttp') _field('xhttpMode', s.profileXhttpMode),
            ]),
          // the choice first, what it opens under it
          ..._part(colors, 'TLS', [
            NikoGroup(
              rows: [
                _choice<String>('security', s.profileSecurity, [
                  ('none', s.profileNone),
                  ('tls', 'TLS'),
                ], type == 'trojan' ? 'tls' : 'none'),
              ],
            ),
          ]),
          if (secured)
            ..._part(
              colors,
              null,
              [
                _field('sni', 'SNI'),
                _field('alpn', 'ALPN'),
                _field('utlsFingerprint', s.profileFingerprint),
                NikoFieldsRow(
                  fields: [
                    (_field('realityPubKey', s.profileRealityKey), false),
                    (_field('realityShortId', s.profileRealityShortId), false),
                  ],
                ),
              ],
              [_switch('allowInsecure', s.profileInsecure)],
            ),
        ];
      case 'ss':
        return [
          ...top,
          ..._part(
            colors,
            null,
            [_field('method', s.profileMethod), _field('password', s.profilePassword, secret: true)],
            [_switch('sUoT', s.profileUot)],
          ),
        ];
      case 'socks':
        // SOCKS4 has no password
        final version = switch (_bean.fields['protocol']) {
          final int protocol => protocol,
          _ => 2,
        };
        return [
          ...top,
          ..._part(
            colors,
            null,
            [_field('username', s.profileUser), if (version == 2) _field('password', s.profilePassword, secret: true)],
            [
              _choice<int>('protocol', s.profileVersion, [(0, 'SOCKS4'), (1, 'SOCKS4A'), (2, 'SOCKS5')], 2, cell: 88),
              _switch('sUoT', s.profileUot, divider: true),
            ],
          ),
        ];
      case 'hysteria':
        return [
          ...top,
          ..._part(colors, null, [
            _field('authPayload', s.profilePassword, secret: true),
            _field('obfuscation', s.profileObfs, secret: true),
          ]),
          ...tls(),
          ..._part(colors, s.profileSpeed, [
            NikoFieldsRow(
              fields: [
                (_number('uploadMbps', s.profileUpload), false),
                (_number('downloadMbps', s.profileDownload), false),
              ],
            ),
            _number('hopInterval', s.profileHopInterval),
          ]),
        ];
      case 'tuic':
        return [
          ...top,
          ..._part(
            colors,
            null,
            [_field('uuid', 'UUID', secret: true), _field('token', s.profilePassword, secret: true)],
            [
              _choice<String>('udpRelayMode', s.profileUdpRelay, [('native', 'native'), ('quic', 'quic')], 'native'),
              _choice<String>(
                'congestionController',
                s.profileCongestion,
                [('cubic', 'cubic'), ('new_reno', 'new_reno'), ('bbr', 'bbr')],
                'bbr',
                cell: 96,
                divider: true,
              ),
            ],
          ),
          ...tls(alpn: true),
        ];
      case 'wg':
        return [
          ...top,
          ..._part(colors, null, [
            _field('localAddress', s.profileLocalAddress),
            _field('privateKey', s.profilePrivateKey, secret: true),
            _field('peerPublicKey', s.profilePeerKey),
            _field('peerPreSharedKey', s.profilePsk, secret: true),
            _number('mtu', 'MTU'),
          ]),
        ];
      case 'naive':
        return [
          ...top,
          ..._part(
            colors,
            null,
            [_field('username', s.profileUser), _field('password', s.profilePassword, secret: true)],
            [
              _choice<String>('proto', s.profileProtocol, [('https', 'HTTPS'), ('quic', 'QUIC')], 'https'),
            ],
          ),
          ...tls(insecure: false),
        ];
      case 'anytls':
        return [
          ...top,
          ..._part(colors, null, [_field('password', s.profilePassword, secret: true)]),
          ...tls(alpn: true, fingerprint: true),
        ];
      case 'shadowtls':
        return [
          ..._part(colors, null, [Text(s.profileShadowTlsSub, style: NikoType.bodySm.style(colors.ink2))]),
          ...top,
          ..._part(colors, null, [_field('password', s.profilePassword, secret: true)], [
            _choice<int>('version', s.profileVersion, [(2, '2'), (3, '3')], 3, cell: 88),
          ]),
          ...tls(alpn: true, fingerprint: true),
        ];
      case 'trojan-go':
        final ws = _text('type') == 'ws';
        return [
          ...top,
          ..._part(colors, null, [_field('password', s.profilePassword, secret: true)], [
            _switch('mux', s.profileMux),
          ]),
          ...tls(),
          ..._part(
            colors,
            s.profileTransport,
            const [],
            [
              // the bean's own default, "original", is no transport too
              _choice<String>('type', s.profileTrojanGoNetwork, [('none', s.profileNone), ('ws', 'WebSocket')], 'none',
                  value: ws ? 'ws' : 'none'),
            ],
          ),
          if (ws) ..._part(colors, null, [_field('host', s.profileHost), _field('path', s.profilePath)]),
          ..._part(colors, 'Shadowsocks', const [], [
            NikoSwitchRow(
              key: const ValueKey('field-encryption'),
              title: s.profileTrojanGoSs,
              on: _bean.hasShadowsocks,
              onChanged: (on) => setState(() => _bean.setShadowsocks(on)),
            ),
          ]),
          if (_bean.hasShadowsocks)
            ..._part(colors, null, [
              _field(ProfileBean.ssMethod, s.profileMethod),
              _field(ProfileBean.ssPassword, s.profilePassword, secret: true),
            ]),
        ];
      case 'mieru':
        final udp = _text('protocol').toUpperCase() == 'UDP';
        return [
          ...top,
          ..._part(
            colors,
            null,
            [
              _field('username', s.profileUser),
              _field('password', s.profilePassword, secret: true),
              // of UDP alone: the core gives TCP none
              if (udp) _number('mtu', 'MTU'),
              _field('trafficPattern', s.profileMieruPattern),
            ],
            [
              _choice<String>('protocol', s.profileProtocol, [('TCP', 'TCP'), ('UDP', 'UDP')], 'TCP',
                  value: udp ? 'UDP' : 'TCP'),
              _choice<String>(
                'multiplexing',
                s.profileMieruMultiplexing,
                [
                  ('', s.profileMieruDefault),
                  ('off', s.profileMieruOff),
                  ('low', s.profileMieruLow),
                  ('middle', s.profileMieruMiddle),
                  ('high', s.profileMieruHigh),
                ],
                '',
                value: _bean.mieru('multiplexing'),
                cell: 96,
                divider: true,
              ),
              _choice<String>(
                'handshakeMode',
                s.profileMieruHandshake,
                [('', s.profileMieruDefault), ('standard', s.profileMieruStandard), ('no_wait', s.profileMieruNoWait)],
                '',
                value: _bean.mieru('handshakeMode'),
                divider: true,
              ),
            ],
          ),
        ];
      case 'ssh':
        final auth = switch (_bean.fields['authType']) {
          final int auth => auth,
          _ => 1,
        };
        return [
          ...top,
          ..._part(colors, null, [_field('username', s.profileUser)]),
          // the choice first, what it opens under it; the other one's secret stays in the bean as it was
          ..._part(colors, s.profileAuth, const [], [
            _choice<int>('authType', s.profileAuthBy, [
              (0, s.profileNone),
              (1, s.profilePassword),
              (2, s.profileAuthKey),
            ], 1),
          ]),
          ..._part(colors, null, [
            if (auth == 1) _field('password', s.profilePassword, secret: true),
            if (auth == 2) ...[
              _lines('privateKey', s.profilePrivateKey),
              _field('privateKeyPassphrase', s.profileKeyPassphrase, secret: true),
            ],
            _lines('publicKey', s.profileSshHostKey),
          ]),
        ];
    }
    return top;
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final s = NikoStrings.of(Localizations.localeOf(context));
    final picking = _bean.type.isEmpty;
    final kind = _bean.kind;
    final problem = !picking && _raw ? _jsonProblem(s) : '';
    final blocked = problem.isNotEmpty || !_raw && _chainProblem(s).isNotEmpty;
    final name = _text('name').trim();
    final page = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 616),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(NikoSpace.s8, NikoSpace.s6, NikoSpace.s8, NikoSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                (widget.draft.isNew ? s.profileNew : s.profileOverline).toUpperCase(),
                style: NikoType.label.style(colors.ink2),
              ),
              const SizedBox(height: NikoSpace.s2),
              Semantics(
                header: true,
                child: Text(
                  picking ? s.profileTypeTitle : (name.isEmpty ? kind.title(s) : name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NikoType.title.style(colors.ink),
                ),
              ),
              const SizedBox(height: NikoSpace.s1),
              Text(picking ? s.profileTypeSub : kind.title(s), style: NikoType.bodySm.style(colors.ink2)),
              if (picking) ...[
                const SizedBox(height: NikoSpace.s6),
                NikoSection(
                  overline: s.profileTypes,
                  rows: [
                    for (final (i, kind) in ProfileKind.all.where((kind) => widget.chains || !kind.chains).indexed)
                      NikoLinkRow(
                        title: kind.title(s),
                        value: kind.form ? null : 'JSON',
                        divider: i > 0,
                        onPressed: () => _pick(kind),
                      ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: NikoSpace.s6),
                if (_bean.hasForm)
                  NikoGroup(
                    rows: [
                      NikoSwitchRow(
                        title: s.profileJson,
                        sub: s.profileJsonSub,
                        on: _raw,
                        enabled: problem.isEmpty,
                        onChanged: _setRaw,
                      ),
                    ],
                  )
                else
                  Text(s.profileJsonOnly, style: NikoType.bodySm.style(colors.ink2)),
                if (_raw) ...[
                  const SizedBox(height: NikoSpace.s6),
                  NikoField(
                    key: const ValueKey('field-json'),
                    label: s.profileJson,
                    value: _json,
                    input: FieldInput.lines,
                    lines: 16,
                    mono: true,
                    onChanged: (value) => setState(() => _json = value),
                  ),
                  if (problem.isNotEmpty) ...[
                    const SizedBox(height: NikoSpace.s2),
                    Semantics(liveRegion: true, child: Text(problem, style: NikoType.bodySm.style(colors.danger))),
                  ],
                ] else
                  ..._form(s, colors, kind),
              ],
              if (_failure case (final code, final text)?) ...[
                const SizedBox(height: NikoSpace.s6),
                NikoBanner(icon: NikoIcons.alert, title: s.profileSaveFailure(code), text: text, danger: true),
              ],
              const SizedBox(height: NikoSpace.s6),
              Row(
                children: [
                  if (!picking) ...[
                    NikoPrimaryButton(label: s.save, onPressed: _saving || blocked ? null : _save),
                    const SizedBox(width: NikoSpace.s3),
                  ],
                  NikoGhostButton(label: s.cancel, onPressed: widget.onDone),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return Stack(
      children: [
        ExcludeSemantics(
          excluding: _picking,
          child: ExcludeFocus(excluding: _picking, child: page),
        ),
        if (_picking)
          Positioned.fill(
            child: ProfilePicker(
              read: widget.profiles ?? () async => const [],
              strings: s,
              title: s.chainPick,
              // no chain in a chain, and no profile twice
              offers: (p) => p.type != 'chain' && !_bean.hops.contains(p.id),
              onClose: () => setState(() => _picking = false),
              onPick: (p) => setState(() {
                _picking = false;
                _known = {...?_known, p.id: p};
                _bean.hops = [..._bean.hops, p.id];
              }),
            ),
          ),
      ],
    );
  }
}

/// A link of a chain: its place and name, its type and address under them, what can be done with it at the end.
class _HopRow extends StatelessWidget {
  const _HopRow({
    super.key,
    required this.title,
    this.sub,
    this.danger = false,
    this.divider = false,
    required this.actions,
  });

  final String title;
  final String? sub;

  /// The profile is no more.
  final bool danger;
  final bool divider;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(border: divider ? Border(top: BorderSide(color: colors.line)) : null),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.only(left: NikoSpace.s4, right: NikoSpace.s1),
          child: Row(
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: NikoType.body.style(danger ? colors.danger : colors.ink),
                      ),
                      if (sub case final sub?)
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: NikoType.bodySm.style(colors.ink2),
                        ),
                    ],
                  ),
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}
