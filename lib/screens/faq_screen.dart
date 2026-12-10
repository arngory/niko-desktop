import 'package:flutter/widgets.dart';

import '../l10n/strings.dart';
import '../theme/niko_theme.dart';
import '../ui/controls.dart';
import '../ui/list.dart';

/// Справка: the questions people ask of the window and a short answer to each, offline (NikoStrings.faqEntries). It
/// opens from the settings' About and goes back there.
class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = NikoStrings.of(Localizations.localeOf(context));
    final items = strings.faqEntries;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(NikoSpace.s5, NikoSpace.s4, NikoSpace.s5, 48),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  NikoGhostButton(label: strings.back, onPressed: onBack),
                  const SizedBox(width: NikoSpace.s3),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        strings.faqTitle,
                        style: NikoType.title.style(colors.ink),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: NikoSpace.s2),
              Text(strings.faqSubtitle, style: NikoType.bodySm.style(colors.ink2)),
              const SizedBox(height: NikoSpace.s6),
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: NikoSpace.s6),
                NikoSection(
                  overline: items[i].$1,
                  rows: [
                    Padding(
                      padding: const EdgeInsets.all(NikoSpace.s4),
                      child: Text(items[i].$2, style: NikoType.body.style(colors.ink)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
