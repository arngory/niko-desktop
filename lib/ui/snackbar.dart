import 'package:flutter/widgets.dart';

import '../theme/niko_theme.dart';
import 'controls.dart';

/// m-snackbar: what was done, on surface-3, and the way back where there is one.
class NikoSnackbar extends StatelessWidget {
  const NikoSnackbar({super.key, required this.text, this.action, this.onAction, this.lines = 2});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  /// How many lines [text] may take.
  final int lines;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: DecoratedBox(
            decoration: BoxDecoration(color: colors.surface3, borderRadius: BorderRadius.circular(NikoRadius.md)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(NikoSpace.s4, NikoSpace.s1, NikoSpace.s1, NikoSpace.s1),
              child: Row(
                children: [
                  Expanded(child: Text(text, maxLines: lines, overflow: TextOverflow.ellipsis, style: NikoType.bodySm.style(colors.ink))),
                  if (action case final label?)
                    NikoGhostButton(label: label, onPressed: onAction)
                  else
                    const SizedBox(height: NikoSize.control),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
