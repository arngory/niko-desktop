import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../daemon/daemon.dart' show UpdateFound, UpdateKind;
import '../l10n/strings.dart';
import '../platform/updates.dart' as platform;
import '../state/updates.dart';
import '../state/window_settings.dart';
import '../theme/niko_theme.dart';
import '../ui/fields.dart';
import '../ui/format.dart';
import '../ui/list.dart';

/// The window's updates in О программе: one row that is what can be done now (check, download, install), the release's
/// page once one is found, and whether the window checks by itself.
class UpdateRows extends StatefulWidget {
  const UpdateRows({
    super.key,
    required this.updates,
    required this.settings,
    required this.strings,
    this.openPage = platform.openPage,
  });

  final UpdateController updates;
  final WindowSettings settings;
  final NikoStrings strings;
  final Future<bool> Function(Uri page) openPage;

  @override
  State<UpdateRows> createState() => _UpdateRowsState();
}

class _UpdateRowsState extends State<UpdateRows> {
  bool _copied = false;
  Timer? _copiedTimer;
  bool _unopened = false;

  UpdateController get _u => widget.updates;
  NikoStrings get _s => widget.strings;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy(String command) async {
    await Clipboard.setData(ClipboardData(text: command));
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(seconds: 3), () => setState(() => _copied = false));
  }

  Future<void> _open(Uri page) async {
    final opened = await widget.openPage(page);
    if (mounted) setState(() => _unopened = !opened);
  }

  Widget _press(String title, String? sub, VoidCallback onPressed) =>
      NikoLinkRow(title: title, sub: sub, lines: 6, onPressed: onPressed);

  Widget _now(UpdateFound? found) {
    final version = found?.version ?? '', size = formatBytes(found?.size ?? 0);
    final problem = switch (_u.problem) { final p? => _s.updateProblem(p, _u.detail), null => null };
    // a file the user installs is there without the service too
    final has = _u.phase == UpdatePhase.installing || _u.phase == UpdatePhase.saved && !_u.installs;
    if (!_u.available && !has) {
      return NikoTextRow(title: _s.updateCheck, sub: _s.updateNoLink);
    }
    switch (_u.phase) {
      case UpdatePhase.idle:
        return _press(_s.updateCheck, problem, _u.check);
      case UpdatePhase.none:
        return _press(_s.updateCheck, problem ?? _s.updateNone, _u.check);
      case UpdatePhase.checking:
        return NikoTextRow(title: _s.updateCheck, sub: _s.updateChecking);
      case UpdatePhase.found:
        return _press(_s.updateFetch(version), problem ?? size, _refetch);
      case UpdatePhase.fetching:
        return _press(_s.updateFetching(version), _s.updateFetchingSub(formatBytes(_u.done), size), _u.cancel);
      case UpdatePhase.installing:
        return NikoTextRow(title: _s.updateInstalling, sub: _s.updateInstallingSub);
      case UpdatePhase.saved:
        final path = _u.file?.path ?? '';
        if (_u.installs) return _press(_s.updateInstall(version), problem ?? _s.updateInstallSub, _u.install);
        final title = _s.updateSaved(version);
        if (_u.kind == UpdateKind.deb) {
          final command = 'sudo apt install ${platform.shellWord(path)}';
          return _press(title, _copied ? _s.updateCopied : _s.updateSavedDeb(command), () => _copy(command));
        }
        return NikoTextRow(
          title: title,
          sub: _u.kind == UpdateKind.setup ? _s.updateSavedSetup(path) : _s.updateSavedPortable(path),
        );
    }
  }

  // the newest version may be another one by now: the daemon then refuses the one found, and it is asked for again
  Future<void> _refetch() async {
    if (_u.problem == UpdateProblem.busy) {
      await _u.check();
      if (_u.problem != null) return;
    }
    if (mounted) await _u.fetch();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_u, widget.settings]),
        builder: (context, _) {
          final colors = NikoTheme.of(context);
          final page = platform.releasePage(_u.found?.version ?? '');
          return CustomPaint(
            foregroundPainter: _Line(colors.line),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _now(_u.found),
                if (page != null)
                  NikoLinkRow(
                    title: _s.updatePage(_u.found!.version),
                    sub: _unopened ? _s.updatePageFailed(page) : _s.updatePageSub,
                    lines: 3,
                    divider: true,
                    onPressed: () => unawaited(_open(page)),
                  ),
                NikoSwitchRow(
                  title: _s.updateAuto,
                  sub: _s.updateAutoSub,
                  on: widget.settings.checkUpdates,
                  divider: true,
                  onChanged: (on) {
                    widget.settings.checkUpdates = on;
                    unawaited(widget.settings.save());
                  },
                ),
              ],
            ),
          );
        },
      );
}

class _Line extends CustomPainter {
  _Line(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Rect.fromLTWH(NikoSpace.s4, 0, size.width - NikoSpace.s4, NikoStroke.hairline), Paint()..color = color);

  @override
  bool shouldRepaint(_Line oldDelegate) => color != oldDelegate.color;
}
