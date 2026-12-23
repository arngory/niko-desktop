import 'dart:async';

import 'package:flutter/widgets.dart';

import '../admin/admin_logic.dart';
import '../admin/admin_model.dart';
import '../admin/node_text.dart';
import '../l10n/admin_strings.dart';
import '../l10n/strings.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/controls.dart';
import '../ui/dialog.dart';
import '../ui/fields.dart';
import '../ui/header.dart';
import '../ui/icons.dart';
import '../ui/list.dart';
import '../ui/pressable.dart';
import '../ui/qr_code.dart';
import '../ui/snackbar.dart';
import 'nodes_screen.dart' show copyText;

/// The admin panel of a node (P-Admin, P-AdminUser, P-AdminInvite, P-AdminServices): the page on top of
/// [AdminModel.pages] in the place of the section Узлы, and over it what is asked ([AdminModel.sheet]). «Назад» leaves
/// the page, on the first one the panel.
class NodeAdminScreen extends StatelessWidget {
  const NodeAdminScreen({super.key, required this.model, required this.onClose});

  final AdminModel model;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: model,
        builder: (context, _) {
          final colors = NikoTheme.of(context);
          final s = NikoStrings.of(Localizations.localeOf(context));
          final t = model.strings();
          final page = model.page;
          final (title, sub) = _title(page, t);
          final view = _PageView(model: model, t: t, s: s, colors: colors);
          return Stack(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final pad = constraints.maxWidth < NikoHeader.narrow ? NikoSpace.s4 : NikoSpace.s8;
                  return SingleChildScrollView(
                    // a page keeps its own scroll: another page starts at its top
                    key: ObjectKey(page),
                    padding: EdgeInsets.fromLTRB(pad, NikoSpace.s4, pad, NikoSpace.s8),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                NikoGhostButton(label: s.back, onPressed: () => model.back() ? null : onClose()),
                                const SizedBox(width: NikoSpace.s3),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Semantics(
                                        header: true,
                                        child: Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: NikoType.title.style(colors.ink),
                                        ),
                                      ),
                                      Text(
                                        sub,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: NikoType.bodySm.style(colors.ink2),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_reads(page))
                                  NikoIconButton(
                                    icon: NikoIcons.rotateCw,
                                    label: t.adRefresh,
                                    muted: true,
                                    onPressed: model.busy ? null : () => unawaited(model.refresh()),
                                  ),
                              ],
                            ),
                            const SizedBox(height: NikoSpace.s4),
                            for (final part in [
                              if (model.error.isNotEmpty)
                                NikoBanner(icon: NikoIcons.alert, title: model.error, danger: true),
                              ...view.parts(page),
                            ]) ...[
                              part,
                              const SizedBox(height: NikoSpace.s6),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              // over the page, wherever it is scrolled to
              if (model.notice case final notice?)
                Positioned(
                  left: NikoSpace.s4,
                  right: NikoSpace.s4,
                  bottom: NikoSpace.s4,
                  child: Center(
                    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: NikoSnackbar(text: notice, lines: 6)),
                  ),
                ),
              if (model.sheet case final sheet?)
                Positioned.fill(child: _SheetView(key: ObjectKey(sheet), sheet: sheet, model: model, t: t, s: s)),
            ],
          );
        },
      );

  bool _reads(AdminPage page) => switch (page) {
        PortsPage() || TextPage() || InvitePage() || NewUserPage() => false,
        _ => true,
      };

  // the page's title, and what it is of: the node, but where the page is a user's or a service's
  (String, String) _title(AdminPage page, AdminStrings t) {
    final node = isolated(model.node.name);
    return switch (page) {
      StatusPage() => (model.node.name, t.manage),
      UsersPage() => (t.adMembers, node),
      UserPage(:final name) => (nodeWords(name), node),
      NewUserPage() => (t.userNew, node),
      InvitePage(:final user) => (t.invite, '${nodeWords(user)} · $node'),
      ServicesPage() => (t.adServices, node),
      ServicePage(:final name) => (nodeWords(name), '${model.service(name)?.s('kind') ?? ''} · $node'),
      NetworkPage() => (t.network, node),
      AttestPage() => (t.adAttest, node),
      AuditPage() => (t.adAudit, node),
      UpdatePage() => (t.update, node),
      MirrorPage() => (t.adReleases, node),
      SummaryPage() => (t.summary, node),
      PortsPage() => (t.adPortsMetrics, node),
      TextPage(:final title) => (title, node),
    };
  }
}

/// The parts of each page, in their order.
class _PageView {
  const _PageView({required this.model, required this.t, required this.s, required this.colors});

  final AdminModel model;
  final AdminStrings t;
  final NikoStrings s;
  final NikoColors colors;

  List<Widget> parts(AdminPage page) => switch (page) {
        final StatusPage page => _status(page),
        UsersPage() => _users(),
        final UserPage page => _user(page),
        final NewUserPage page => _newUser(page),
        final InvitePage page => _invite(page),
        ServicesPage() => _services(),
        final ServicePage page => _service(page),
        NetworkPage() => _network(),
        AttestPage() => _attest(),
        AuditPage() => _audit(),
        UpdatePage() => _update(),
        MirrorPage() => _mirror(),
        SummaryPage() => _summary(),
        PortsPage() => _ports(),
        final TextPage page => _text(page),
      };

  // ---- the pieces

  Widget _note(String text, {bool danger = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4),
        child: Text(text, style: NikoType.bodySm.style(danger ? colors.danger : colors.ink2)),
      );

  /// What a page shows before its data: that it is being read, or nothing (the banner says why not).
  List<Widget> _waiting() => [if (model.busy) _note(t.adLoading)];

  Widget _near(List<Widget> parts) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, part) in parts.indexed) ...[if (i > 0) const SizedBox(height: NikoSpace.s2), part],
        ],
      );

  /// A row that leads somewhere, [sub] in as many lines as it needs.
  Widget _link(String title, VoidCallback onPressed, {String? sub, String? value, bool divider = false}) =>
      NikoLinkRow(title: title, sub: sub, value: value, lines: 12, divider: divider, onPressed: onPressed);

  Widget _warnings(List<String> lines) => _near([
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4),
          child: Semantics(
            header: true,
            child: Text(t.warnings.toUpperCase(), style: NikoType.label.style(colors.ink2)),
          ),
        ),
        for (final line in lines) NikoBanner(icon: NikoIcons.alert, title: line, danger: true),
      ]);

  Widget _plus(String label, VoidCallback onPressed) =>
      NikoIconButton(icon: NikoIcons.plus, label: label, small: true, muted: true, onPressed: onPressed);

  Widget _button(String label, VoidCallback? onPressed) =>
      Align(alignment: AlignmentDirectional.centerStart, child: NikoPrimaryButton(label: label, onPressed: onPressed));

  String _onOff({required bool on}) => on ? t.adOn : t.adOff;

  // ---- P-Admin

  List<Widget> _status(StatusPage page) {
    final status = model.status, self = model.self;
    if (status == null || self == null) return _waiting();
    final warnings = nodeLines(status);
    final update = model.update, mirror = model.mirror, summary = model.summary, attest = model.attest;
    final spa = status.strs('spaPorts').map(nodeWords).join(', ');
    final latest = update == null ? null : newerRelease(update);
    final cidrs = model.access?.strs('cidrs') ?? const [];
    final nameChanged = page.name != null && page.name != status.s('name');
    final noteChanged = page.note != null && page.note != status.s('note');
    return [
      if (warnings.isNotEmpty) _warnings(warnings),
      if (hasName(status))
        _near([
          NikoField(
            key: const ValueKey('admin-name'),
            label: t.adNodeName,
            value: page.name ?? status.s('name'),
            onChanged: (text) => model.edit(() => page.name = text),
            onSubmit: () => unawaited(model.saveName()),
          ),
          if (nameChanged) ...[_note(t.nodeNameHelp), _button(t.adSave, () => unawaited(model.saveName()))],
        ]),
      if (hasNote(status))
        _near([
          NikoField(
            key: const ValueKey('admin-note'),
            label: t.adNote,
            value: page.note ?? status.s('note'),
            onChanged: (text) => model.edit(() => page
              ..note = text
              ..noteError = ''),
            onSubmit: () => unawaited(model.saveNote()),
          ),
          if (page.noteError.isNotEmpty) _note(page.noteError, danger: true) else if (noteChanged) _note(t.nodeNoteHelp),
          if (noteChanged) _button(t.adSave, () => unawaited(model.saveNote())),
        ]),
      NikoGroup(
        rows: [
          _link(t.adMembers, () => model.open(UsersPage()), value: '${status.l('users')}'),
          _link(t.adServices, () => model.open(ServicesPage()), value: '${status.l('services')}', divider: true),
          _link(t.network, () => model.open(NetworkPage()), divider: true),
          if (update != null)
            _link(
              t.adVersion,
              () => model.open(UpdatePage()),
              value: latest == null ? update.s('installed') : '${update.s('installed')} → $latest',
              divider: true,
            ),
          _link(t.adAudit, () => model.open(AuditPage()), divider: true),
          if (mirror != null)
            _link(t.adReleases, () => model.open(MirrorPage()), value: _onOff(on: mirror.b('enabled')), divider: true),
          if (summary != null)
            _link(t.summary, () => model.open(SummaryPage()), value: _onOff(on: summary.b('enabled')), divider: true),
          if (attest != null)
            _link(t.adAttest, () => model.open(AttestPage()), value: attestModeText(attest, t), divider: true),
          _link(t.adPortsMetrics, () => model.open(PortsPage()), divider: true),
          _link(
            t.adSsh,
            () => unawaited(model.editAccess()),
            value: cidrs.isEmpty ? t.adOff : '${cidrs.length}',
            divider: true,
          ),
        ],
      ),
      NikoSection(
        overline: t.adNode,
        rows: [
          NikoTextRow(title: '${nodeWords(status.s('host'))} · ${nodeWords(status.s('version'))}', sub: status.s('nodeId'), mono: true),
          NikoTextRow(title: t.thisDevice, sub: nodeWords('${self.s('user')}/${self.s('name')} · ${self.s('role')}')),
          NikoInfoRow(title: t.adDevices, value: '${status.l('activeDevices')}'),
          NikoTextRow(title: t.spaPorts, sub: spa.isEmpty ? '—' : spa, mono: true),
        ],
      ),
    ];
  }

  // ---- the users

  List<Widget> _users() {
    final users = model.users;
    if (users == null) return _waiting();
    return [
      _near([
        NikoSection(
          overline: t.adMembers,
          action: _plus(t.userNew, () => model.open(NewUserPage())),
          rows: [
            if (users.isEmpty) NikoTextRow(title: t.empty, sub: ''),
            for (final (i, user) in users.indexed)
              _link(
                nodeWords(user.s('name')),
                () => model.open(UserPage(user.s('name'))),
                sub: [if (!user.b('enabled')) t.disabled, userFacts(user, t)].join(' · '),
                divider: i > 0,
              ),
          ],
        ),
        // how a user gets the node, under the users
        _note(t.usersHelp),
      ]),
    ];
  }

  List<Widget> _user(UserPage page) {
    final name = page.name;
    final user = model.user(name);
    if (user == null) return _waiting();
    final note = nodeNote(user.s('note'));
    final has = user.strs('services');
    final services = model.services ?? const [];
    final list = model.devicesOf == name ? model.devices : null;
    final rows = list == null ? const <DeviceRow>[] : deviceRows(list, model.proofs, t);
    return [
      NikoGroup(
        rows: [
          NikoSwitchRow(title: t.adAccessOn, on: user.b('enabled'), onChanged: (on) => unawaited(model.setUserEnabled(name, on: on))),
          _link(
            t.adExpiry,
            () => unawaited(model.expiry(name)),
            sub: expiryText(user, t, model.now().millisecondsSinceEpoch ~/ 1000),
            divider: true,
          ),
          _link(t.adTraffic, () => unawaited(model.traffic(name)), sub: trafficText(user, t), divider: true),
          if (note.isNotEmpty) NikoTextRow(title: t.adNote, sub: isolated(note)),
        ],
      ),
      NikoSection(
        overline: t.adDevices,
        action: _plus(t.invite, () => model.open(InvitePage(name))),
        rows: [
          if (rows.isEmpty) NikoTextRow(title: list == null && model.busy ? t.adLoading : t.empty, sub: ''),
          for (final device in rows)
            _EndRow(
              row: NikoTextRow(title: device.title, sub: device.sub),
              end: device.revocable
                  ? NikoIconButton(
                      icon: NikoIcons.close,
                      label: '${t.adRevoke} ${device.name}',
                      muted: true,
                      small: true,
                      onPressed: () => unawaited(model.revoke(name, device)),
                    )
                  : null,
            ),
        ],
      ),
      if (services.isEmpty)
        _note(t.userNoServices)
      else
        NikoSection(
          overline: t.adServices,
          rows: [
            for (final (i, service) in services.indexed)
              NikoSwitchRow(
                title: _serviceTitle(service),
                on: has.contains(service.s('name')),
                divider: i > 0,
                onChanged: (on) => unawaited(model.setUserService(name, service.s('name'), on: on)),
              ),
          ],
        ),
      NikoGroup(
        rows: [
          _link(t.renew, () => unawaited(model.renew(name))),
          _link(t.deleteUserTitle, () => unawaited(model.deleteUser(name)), divider: true),
        ],
      ),
    ];
  }

  String _serviceTitle(Json service) => [
        nodeWords(service.s('name')),
        if (service.s('kind') != service.s('name')) service.s('kind'),
        if (!service.b('enabled')) t.disabled,
        if (awaitsApply(service)) t.awaitsApply,
      ].join(' · ');

  List<Widget> _newUser(NewUserPage page) {
    final services = model.services;
    return [
      _near([
        NikoField(label: t.userName, value: page.name, onChanged: (v) => model.edit(() => page.name = v)),
        NikoFieldsRow(
          fields: [
            (NikoField(label: t.userDays, value: page.days, input: FieldInput.port, onChanged: (v) => model.edit(() => page.days = v)), false),
            (NikoField(label: t.userGb, value: page.gb, input: FieldInput.port, onChanged: (v) => model.edit(() => page.gb = v)), false),
          ],
        ),
        NikoField(label: t.userNote, value: page.note, onChanged: (v) => model.edit(() => page.note = v)),
      ]),
      if (services == null)
        ..._waiting()
      else if (services.isEmpty)
        _note(t.userNoServices)
      else
        NikoSection(
          overline: t.adServices,
          rows: [
            for (final (i, service) in services.indexed)
              NikoSwitchRow(
                title: _serviceTitle(service),
                on: page.services?.contains(service.s('name')) ?? false,
                divider: i > 0,
                onChanged: (on) => model.edit(() {
                  final ticked = page.services ??= {};
                  on ? ticked.add(service.s('name')) : ticked.remove(service.s('name'));
                }),
              ),
          ],
        ),
      // the services the user gets are part of the form: not sent before they are read
      _button(t.userCreate, model.busy || services == null ? null : () => unawaited(model.createUser())),
    ];
  }

  // ---- P-AdminInvite

  List<Widget> _invite(InvitePage page) {
    final result = page.result;
    void change(void Function() set) => model.edit(() {
          set();
          page.result = null;
        });
    return [
      // over the form, so that it is seen without scrolling
      if (result != null) ...[
        if (encodeQr(result.code) case final qr?) Center(child: NikoQrCode(image: qr, label: t.invite)),
        if (result.pin.isNotEmpty)
          Center(
            child: Text(
              [for (var i = 0; i < result.pin.length; i += 3) result.pin.substring(i, (i + 3).clamp(0, result.pin.length))].join(' '),
              style: NikoType.title.style(colors.ink),
            ),
          ),
        Center(
          child: NikoTonalButton(
            label: s.copy,
            onPressed: () => unawaited(copyText(result.code).then((_) => model.say(s.copied))),
          ),
        ),
        _note(result.message),
      ],
      NikoField(label: t.adDevice, value: page.device, onChanged: (v) => change(() => page.device = v)),
      _near([
        NikoGroup(
          rows: [
            NikoChoiceRow<String>(
              title: t.adRole,
              choices: [('user', t.adRoleUser), ('admin', t.adAdmin)],
              value: page.role,
              cell: 128,
              onChanged: (role) => change(() => page.role = role),
            ),
            _link(t.adTtl, () => unawaited(model.pickTtl()), value: t.ttls[page.ttl], divider: true),
            NikoSwitchRow(title: t.adPin, sub: t.adPinSub, on: page.pin, divider: true, onChanged: (on) => change(() => page.pin = on)),
          ],
        ),
        _note(page.role == 'admin' ? t.roleAdmin : t.roleUser),
      ]),
      if (result == null) ...[
        _note(page.created ? t.inviteHelpCreated(nodeWords(page.user)) : t.inviteHelp(nodeWords(page.user))),
        _button(t.inviteCreate, model.busy ? null : () => unawaited(model.createInvite())),
      ],
    ];
  }

  // ---- P-AdminServices

  List<Widget> _services() {
    final services = model.services;
    if (services == null) return _waiting();
    return [
      ?_awaits(services.any(awaitsApply)),
      NikoSection(
        overline: t.adServices,
        action: _plus(t.serviceKind, () => unawaited(model.newService())),
        rows: [
          if (services.isEmpty) NikoTextRow(title: t.empty, sub: ''),
          for (final (i, service) in services.indexed)
            _link(
              nodeWords(service.s('name')),
              () => model.open(ServicePage(service.s('name'))),
              sub: [
                [service.s('kind'), _serviceFacts(service)].join(' · '),
                if (awaitsApply(service)) t.awaitsApply,
              ].join('\n'),
              value: _onOff(on: service.b('enabled')),
              divider: i > 0,
            ),
        ],
      ),
    ];
  }

  String _serviceFacts(Json service) => 'id ${service.l('id')} · ${adminDate(service.l('createdAt'))}';

  /// Services that wait for rayctl apply on the node: the Apply button where root allows it, else what root has to run
  /// there; and what the apply asked for here does or did.
  Widget? _awaits(bool waiting) {
    final progress = model.applyProgress;
    if (!waiting && progress == null) return null;
    return _near([
      if (waiting) NikoBanner(icon: NikoIcons.alert, title: model.remoteApply ? t.awaitsApplyRemote : t.awaitsApplyHint),
      if (progress != null) Semantics(liveRegion: true, child: _note(progress)),
      if (waiting && model.remoteApply && !model.applyRunning)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: NikoTonalButton(label: t.apply, onPressed: () => unawaited(model.apply())),
        ),
    ]);
  }

  List<Widget> _service(ServicePage page) {
    final name = page.name;
    final service = model.service(name);
    if (service == null) return _waiting();
    final options = optionsOf(service, t);
    final key = keyOf(service.s('kind'));
    return [
      ?_awaits(awaitsApply(service)),
      NikoGroup(
        rows: [
          NikoSwitchRow(
            title: t.adServiceOn,
            sub: _serviceFacts(service),
            on: service.b('enabled'),
            onChanged: (on) => unawaited(model.setServiceEnabled(name, on: on)),
          ),
        ],
      ),
      if (options.isNotEmpty)
        NikoSection(
          overline: t.options,
          rows: [
            for (final (i, option) in options.indexed)
              _link(option.title, () => unawaited(model.setOption(name, option)), sub: nodeWords(option.current), divider: i > 0),
          ],
        ),
      if (key != null)
        NikoSection(
          overline: t.adKeys,
          rows: [
            _link(
              switch (key) {
                ServiceKey.reality => t.rotate,
                ServiceKey.seal => t.rotateSeal,
                ServiceKey.service => t.rotateService,
              },
              () => unawaited(model.rotate(name, key)),
            ),
          ],
        ),
      NikoGroup(rows: [_link(t.deleteServiceTitle, () => unawaited(model.deleteService(name)))]),
    ];
  }

  // ---- the network

  List<Widget> _network() {
    if (!model.networkRead) return _waiting();
    final dns = dnsSummary(model.dns, t);
    final zones = model.zones;
    return [
      if (dns != null || zones != null)
        NikoGroup(
          rows: [
            if (dns != null) _link(t.dns, () => unawaited(model.editDns()), sub: dns.$1),
            if (zones != null)
              _link(t.dnsCheck, () => unawaited(model.checkZones()), sub: zonesSummary(zones, t), divider: dns != null),
          ],
        ),
      if (model.relays.isNotEmpty)
        NikoSection(
          overline: t.adRelays,
          rows: [
            for (final (i, relay) in model.relays.indexed)
              _link(
                t.relay(nodeWords(relay.s('name'))),
                () => unawaited(model.editRelay(relay.s('name'))),
                sub: [
                  nodeWords(relay.s('address')),
                  adminDate(relay.l('createdAt')),
                  if (relay.l('probePort') > 0) 'probe ${relay.l('probePort')}',
                ].join(' · '),
                divider: i > 0,
              ),
          ],
        ),
      // adding or removing a relay is root's on the node only (api-v1 §5)
      _note(t.relaysRoot),
    ];
  }

  // ---- app attest

  List<Widget> _attest() {
    final attest = model.attest;
    if (attest == null) return _waiting();
    final notEnforced = nodeLines(attest, 'notEnforced');
    final mode = attestModeOf(attest);
    return [
      if (notEnforced.isNotEmpty) _warnings(notEnforced),
      _near([
        NikoSection(
          overline: t.adAttestMode,
          rows: [
            for (final (i, m) in attestModes.indexed)
              _PickRow(
                title: switch (m) { 'off' => t.adAttestOff, 'consider' => t.adAttestConsider, _ => t.adAttestStrict },
                sub: switch (m) { 'off' => t.adAttestOffSub, 'consider' => t.adAttestConsiderSub, _ => t.adAttestStrictSub },
                on: m == mode,
                divider: i > 0,
                onPressed: () => unawaited(model.setAttestMode(m)),
              ),
          ],
        ),
        // what the mode does not close, whatever it is
        _note(t.adAttestNaiveOnly),
      ]),
      _near([
        NikoGroup(
          rows: [
            NikoSwitchRow(
              title: t.adAttestDeny,
              sub: t.adAttestDenySub,
              on: attest.b('unattestedDeny'),
              onChanged: (on) => unawaited(model.setAttestDeny(on: on)),
            ),
            NikoSwitchRow(
              title: t.adAttestRkp,
              sub: t.adAttestRkpSub,
              on: attest.b('rkpOnly'),
              divider: true,
              onChanged: (on) => unawaited(model.setAttestRkp(on: on)),
            ),
            _link(t.adAttestPatch, () => unawaited(model.editPatchAge()), value: t.adAttestMonths(attest.l('patchAge')), divider: true),
          ],
        ),
        _note(t.adAttestSwitchesHelp),
      ]),
      _attestList(t.adAttestTags, AttestList.tags, [for (final tag in attest.strs('allow')) (tag, nodeWords(tag), '')]),
      _attestList(t.adAttestTrusted, AttestList.trusted, [for (final user in attest.strs('exempt')) (user, nodeWords(user), '')]),
      _attestList(t.adAttestBoot, AttestList.bootKeys, [
        for (final key in attest.arr('bootKeys'))
          (key.s('sha256'), key.s('name').isEmpty ? nodeNote(key.s('sha256'), 8) : nodeWords(key.s('name')), nodeWords(key.s('sha256'))),
      ]),
      _note(attestFacts(attest, t)),
    ];
  }

  Widget _attestList(String title, AttestList list, List<(String, String, String)> rows) => NikoSection(
        overline: title,
        action: _plus('${t.adAttestAdd}: $title', () => unawaited(model.addAttest(list))),
        rows: [
          if (rows.isEmpty) NikoTextRow(title: t.empty, sub: ''),
          for (final (id, name, sub) in rows)
            _EndRow(
              row: NikoTextRow(title: name, sub: sub, mono: true),
              end: NikoIconButton(
                icon: NikoIcons.close,
                label: '${t.adAttestRemove} $name',
                muted: true,
                small: true,
                onPressed: () => unawaited(model.removeAttest(list, id)),
              ),
            ),
        ],
      );

  // ---- the audit, the update, the releases, the summaries, the ports and metrics

  List<Widget> _audit() {
    final audit = model.audit;
    if (audit == null) return _waiting();
    if (audit.isEmpty) return [_note(t.empty)];
    return [
      NikoGroup(
        rows: [
          for (final entry in audit)
            NikoTextRow(
              title: [entry.s('action'), entry.s('target')].map(nodeWords).where((p) => p.isNotEmpty).join(' '),
              sub: [adminDate(entry.l('time')), nodeWords(entry.s('actor')), nodeWords(entry.s('result'))].where((p) => p.isNotEmpty).join(' · '),
            ),
        ],
      ),
    ];
  }

  List<Widget> _update() {
    if (model.updateProgress case final progress?) return [Semantics(liveRegion: true, child: _note(progress))];
    final update = model.update;
    if (update == null) return _waiting();
    final latest = newerRelease(update);
    final remote = update.s('remote') == 'on';
    final rows = [
      if (remote) ...[
        if (latest != null)
          (t.updateTo(latest), () => unawaited(model.updateTo(latest)))
        else
          (t.updateLatest, () => unawaited(model.updateTo('latest'))),
        (t.updateVersion, () => unawaited(model.updateToTyped())),
      ],
      if (update.arr('relays').isNotEmpty) (t.adRelays, model.showRelays),
    ];
    return [
      _note([updateSummary(update, t), if (!remote) t.updateRemoteHelp].join('\n\n')),
      if (rows.isNotEmpty) NikoGroup(rows: [for (final (i, (title, go)) in rows.indexed) _link(title, go, divider: i > 0)]),
    ];
  }

  List<Widget> _mirror() {
    final mirror = model.mirror;
    if (mirror == null) return _waiting();
    return [
      NikoGroup(rows: [NikoSwitchRow(title: t.mirror, on: mirror.b('enabled'), onChanged: (on) => unawaited(model.toggleMirror(on: on)))]),
      _note(mirrorSummary(mirror, t)),
    ];
  }

  List<Widget> _summary() {
    final summary = model.summary;
    if (summary == null) return _waiting();
    return [
      NikoGroup(rows: [NikoSwitchRow(title: t.summary, on: summary.b('enabled'), onChanged: (on) => unawaited(model.toggleSummary(on: on)))]),
      _note(summaryText(summary, t)),
      if (summary.b('enabled')) NikoGroup(rows: [_link(t.summaryNetworks, model.showNetworks)]),
    ];
  }

  List<Widget> _ports() => [
        NikoGroup(
          rows: [
            if (!model.noPorts) _link(t.ports, () => unawaited(model.showPorts()), sub: t.portsSummary),
            _link(t.metrics, () => unawaited(model.showMetrics()), sub: t.metricsSummary, divider: !model.noPorts),
          ],
        ),
      ];

  List<Widget> _text(TextPage page) => [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: NikoTonalButton(label: s.copy, onPressed: () => unawaited(copyText(page.text).then((_) => model.say(s.copied)))),
        ),
        Text(page.text, style: (page.mono ? NikoType.code : NikoType.bodySm).style(colors.ink)),
      ];
}

/// A row that only says something, with a button at its end.
class _EndRow extends StatelessWidget {
  const _EndRow({required this.row, this.end});

  final Widget row;
  final Widget? end;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: row),
          if (end != null) Padding(padding: const EdgeInsetsDirectional.only(end: NikoSpace.s2), child: end),
        ],
      );
}

/// One of several to pick: a mark where it is the one in effect ([on] null: an action, without a mark).
class _PickRow extends StatelessWidget {
  const _PickRow({required this.title, this.sub = '', this.on, this.divider = false, required this.onPressed});

  final String title;
  final String sub;
  final bool? on;
  final bool divider;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    return Semantics(
      button: on == null,
      inMutuallyExclusiveGroup: on != null,
      checked: on,
      label: sub.isEmpty ? title : '$title, $sub',
      excludeSemantics: true,
      child: NikoPressable(
        radius: 0,
        onPressed: onPressed,
        builder: (context, state) => DecoratedBox(
          decoration: BoxDecoration(
            color: state.pressed ? colors.surface2 : null,
            border: divider ? Border(top: BorderSide(color: colors.line, width: NikoStroke.hairline)) : null,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: NikoSpace.s4, vertical: NikoSpace.s3),
              child: Row(
                children: [
                  if (on case final on?) ...[NikoRadio(on: on), const SizedBox(width: NikoSpace.s3)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: NikoType.body.style(colors.ink)),
                        if (sub.isNotEmpty) Text(sub, style: NikoType.bodySm.style(colors.ink2)),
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
  }
}

/// What is asked over a page: a question, a text to read, rows to pick one of, fields to fill.
class _SheetView extends StatefulWidget {
  const _SheetView({super.key, required this.sheet, required this.model, required this.t, required this.s});

  final AdminSheet sheet;
  final AdminModel model;
  final AdminStrings t;
  final NikoStrings s;

  @override
  State<_SheetView> createState() => _SheetViewState();
}

class _SheetViewState extends State<_SheetView> {
  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final model = widget.model, t = widget.t;
    final node = isolated(model.node.name);
    Widget text(String text, {bool quiet = false, bool danger = false}) => Padding(
          padding: const EdgeInsets.only(bottom: NikoSpace.s4),
          child: Text(
            text,
            style: (quiet ? NikoType.bodySm : NikoType.body).style(danger ? colors.danger : quiet ? colors.ink2 : colors.ink),
          ),
        );
    return switch (widget.sheet) {
      ConfirmSheet(text: final question) => NikoDialog(
          title: node,
          body: text(question),
          cancelLabel: t.adCancel,
          saveLabel: t.yes,
          onClose: model.answer,
          onSave: () => model.answer(true),
        ),
      MessageSheet(text: final said) => NikoDialog(
          title: node,
          body: text(said),
          cancelLabel: widget.s.close,
          onClose: model.answer,
        ),
      ChoiceSheet(:final title, :final options, :final selected) => NikoDialog(
          title: title,
          cancelLabel: t.adCancel,
          onClose: model.answer,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, option) in options.indexed)
                _PickRow(
                  title: option,
                  on: selected == null ? null : i == selected,
                  divider: i > 0,
                  onPressed: () => model.answer(i),
                ),
              const SizedBox(height: NikoSpace.s4),
            ],
          ),
        ),
      InputSheet(:final title, :final fields, :final help, :final error, :final values) => NikoDialog(
          title: title,
          cancelLabel: t.adCancel,
          saveLabel: t.adOk,
          onClose: model.answer,
          onSave: () => model.answer(List.of(values)),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (help.isNotEmpty) text(help, quiet: true),
              if (error.isNotEmpty) Semantics(liveRegion: true, child: text(error, quiet: true, danger: true)),
              for (final (i, field) in fields.indexed) ...[
                NikoField(
                  label: field.label,
                  value: values[i],
                  input: field.input,
                  onChanged: (value) => setState(() => values[i] = value),
                  onSubmit: fields.length == 1 && field.input != FieldInput.lines ? () => model.answer(List.of(values)) : null,
                ),
                const SizedBox(height: NikoSpace.s4),
              ],
            ],
          ),
        ),
    };
  }
}
