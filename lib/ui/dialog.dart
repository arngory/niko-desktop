import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/niko_theme.dart';
import 'banner.dart';
import 'controls.dart';
import 'icons.dart';

/// A modal dialog over the current screen (m-dialog): scrim, surface-1 card with radius-md, headline, body, optional
/// error banner, and Cancel/Save actions. Explicitly requests focus into its own [FocusScopeNode] so Tab stays inside
/// and Escape closes the dialog even when focus started in the header.
class NikoDialog extends StatefulWidget {
  const NikoDialog({
    super.key,
    required this.title,
    required this.body,
    required this.cancelLabel,
    this.saveLabel,
    required this.onClose,
    this.onSave,
    this.errorTitle = '',
    this.error = '',
    this.maxWidth = 480,
  });

  final String title;
  final Widget body;
  final String cancelLabel;

  /// Null: the dialog only says something, and [cancelLabel] closes it.
  final String? saveLabel;
  final VoidCallback onClose;
  final VoidCallback? onSave;
  final String errorTitle;
  final String error;
  final double maxWidth;

  @override
  State<NikoDialog> createState() => _NikoDialogState();
}

class _NikoDialogState extends State<NikoDialog> {
  final _scope = FocusScopeNode();

  @override
  void initState() {
    super.initState();
    // autofocus is skipped when an outer scope (such as the header) already holds focus
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scope.requestFocus();
      // a dialog with a field is opened to type in it
      _scope.descendants.where((node) => _fieldOf(node) != null).firstOrNull?.requestFocus();
    });
  }

  static EditableText? _fieldOf(FocusNode node) =>
      node.canRequestFocus ? node.context?.findAncestorWidgetOfExactType<EditableText>() : null;

  static bool _isSearch(FocusNode node) => node.context?.findAncestorWidgetOfExactType<NikoSearchField>() != null;

  // Enter in a field of one line goes to the next field, and from the last one it is the dialog's own button, where that
  // is shown. A search in the dialog has nothing to send
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    final enter = event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter;
    final at = _scope.focusedChild;
    if (event is! KeyDownEvent || !enter || at == null || _fieldOf(at)?.maxLines != 1) return KeyEventResult.ignored;
    if (_isSearch(at)) return KeyEventResult.handled;
    // as they stand, not as they came
    final fields = _scope.descendants.where((node) => _fieldOf(node) != null && !_isSearch(node)).toList()
      ..sort((a, b) {
        final down = a.rect.top.compareTo(b.rect.top);
        return down != 0 ? down : a.rect.left.compareTo(b.rect.left);
      });
    final next = fields.indexOf(at) + 1;
    if (next < fields.length) {
      fields[next].requestFocus();
    } else if (widget.saveLabel != null) {
      widget.onSave?.call();
    }
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    return Shortcuts(
      shortcuts: const {SingleActivator(LogicalKeyboardKey.escape): DismissIntent()},
      child: Actions(
        actions: {DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) => widget.onClose())},
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(onTap: widget.onClose, child: ColoredBox(color: colors.scrim)),
            ),
            Center(
              child: FocusScope(
                node: _scope,
                autofocus: true,
                onKeyEvent: _onKey,
                child: Semantics(
                  scopesRoute: true,
                  namesRoute: true,
                  explicitChildNodes: true,
                  label: widget.title,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: widget.maxWidth),
                    child: Padding(
                      padding: const EdgeInsets.all(NikoSpace.s5),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface1,
                          borderRadius: BorderRadius.circular(NikoRadius.md),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(NikoSpace.s6),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // what does not fit scrolls; the buttons stay in sight
                              Flexible(
                                child: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Semantics(
                                        header: true,
                                        child: Text(widget.title, style: NikoType.headline.style(colors.ink)),
                                      ),
                                      const SizedBox(height: NikoSpace.s5),
                                      widget.body,
                                    ],
                                  ),
                                ),
                              ),
                              // why it was not saved: beside the button that was pressed
                              if (widget.error.isNotEmpty) ...[
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxHeight: 160),
                                  child: SingleChildScrollView(
                                    child: NikoBanner(
                                      icon: NikoIcons.alert,
                                      title: widget.errorTitle,
                                      text: widget.error,
                                      danger: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: NikoSpace.s4),
                              ],
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  NikoGhostButton(label: widget.cancelLabel, onPressed: widget.onClose),
                                  if (widget.saveLabel case final save?) ...[
                                    const SizedBox(width: NikoSpace.s2),
                                    NikoPrimaryButton(label: save, onPressed: widget.onSave),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
