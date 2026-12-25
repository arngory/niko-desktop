import 'package:flutter/widgets.dart';
import 'package:grpc/grpc.dart' show GrpcError;

import '../daemon/daemon.dart' show daemonError;
import '../l10n/strings.dart';
import '../theme/niko_theme.dart';
import '../ui/banner.dart';
import '../ui/controls.dart';
import '../ui/dialog.dart';
import '../ui/icons.dart';
import '../ui/qr_code.dart';

/// «Поделиться»: the link to give a profile by, and its QR code. The link carries the profile's credentials, so it
/// is dots, and the code with it, until «Показать»; it is asked of the daemon when the dialog opens, held here and
/// nowhere else, and said in no log line and no error text.
class ShareDialog extends StatefulWidget {
  const ShareDialog({
    super.key,
    required this.name,
    required this.strings,
    required this.load,
    this.loadConfig,
    required this.copy,
    required this.onClose,
  });

  final String name;
  final NikoStrings strings;

  /// Asks the daemon for the link (NikoService.ShareProfile).
  final Future<String> Function() load;

  /// Asks the daemon for the core's config of the profile (NikoService.ExportConfig), copied and never shown; null: a
  /// daemon that builds none.
  final Future<String> Function()? loadConfig;
  final Future<void> Function(String link) copy;
  final VoidCallback onClose;

  @override
  State<ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<ShareDialog> {
  String? _link;
  int? _code;
  String _error = '';
  bool _shown = false;
  bool _copied = false;
  bool _configCopied = false;
  bool _configFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final link = await widget.load();
      if (mounted) setState(() => _link = link);
    } catch (e) {
      if (mounted) {
        setState(() {
          _code = e is GrpcError ? e.code : null;
          _error = daemonError(e);
        });
      }
    }
  }

  // the last thing copied alone is said, and no failure before it
  void _done({required bool config}) => setState(() {
        _copied = !config;
        _configCopied = config;
        _error = '';
      });

  Future<void> _copy() async {
    final link = _link;
    if (link == null) return;
    try {
      await widget.copy(link);
      if (mounted) _done(config: false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _code = null;
          _configFailed = false;
          _error = daemonError(e);
        });
      }
    }
  }

  Future<void> _copyConfig() async {
    try {
      await widget.copy(await widget.loadConfig!());
      if (mounted) _done(config: true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _code = e is GrpcError ? e.code : null;
          _configFailed = true;
          _configCopied = false;
          _error = daemonError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final s = widget.strings;
    final link = _link;
    final qr = link != null && _shown ? encodeQr(link) : null;
    return NikoDialog(
      title: s.shareTitle(widget.name),
      maxWidth: 420,
      cancelLabel: s.close,
      saveLabel: s.copy,
      errorTitle: _error.isEmpty
          ? ''
          : _code == null
              ? s.shareCopyFailed
              : _configFailed
                  ? s.shareConfigFailure(_code)
                  : s.shareFailure(_code),
      error: _error,
      onClose: widget.onClose,
      onSave: link == null ? null : _copy,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (link != null) ...[
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    label: _shown ? link : s.shareHidden,
                    excludeSemantics: true,
                    child: Text(
                      _shown ? link : '•' * 24,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: NikoType.code.style(colors.ink2),
                    ),
                  ),
                ),
                NikoGhostButton(
                  label: _shown ? s.shareHide : s.shareShow,
                  onPressed: () => setState(() => _shown = !_shown),
                ),
              ],
            ),
            if (_shown) ...[
              const SizedBox(height: NikoSpace.s4),
              if (qr != null)
                Center(
                  child: NikoQrCode(image: qr, label: s.shareQrLabel(widget.name)),
                )
              else
                NikoBanner(icon: NikoIcons.alert, title: s.shareQrTooLong),
            ],
            if (_copied) ...[
              const SizedBox(height: NikoSpace.s3),
              Text(s.copied, style: NikoType.bodySm.style(colors.ink2)),
            ],
            const SizedBox(height: NikoSpace.s4),
          ] else if (_error.isEmpty)
            const SizedBox(height: NikoSpace.s4),
          if (widget.loadConfig != null) ...[
            Text(s.shareConfigSub, style: NikoType.bodySm.style(colors.ink2)),
            const SizedBox(height: NikoSpace.s2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: NikoTonalButton(label: s.shareConfig, onPressed: _copyConfig),
            ),
            if (_configCopied) ...[
              const SizedBox(height: NikoSpace.s3),
              Text(s.shareConfigCopied, style: NikoType.bodySm.style(colors.ink2)),
            ],
            const SizedBox(height: NikoSpace.s4),
          ],
        ],
      ),
    );
  }
}
