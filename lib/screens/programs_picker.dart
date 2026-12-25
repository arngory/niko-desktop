import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/widgets.dart';

import '../l10n/strings.dart';
import '../platform/programs.dart';
import '../theme/niko_theme.dart';
import '../ui/controls.dart';
import '../ui/fields.dart';

/// Picks programs from those that run now, for a field of programs a line each ([text]): a button, then the list with
/// a search, each program on or off by its name, as an update of a program often moves its file.
class ProgramsPicker extends StatefulWidget {
  const ProgramsPicker({super.key, required this.text, required this.onChanged, required this.strings});

  final String text;
  final ValueChanged<String> onChanged;
  final NikoStrings strings;

  /// Lists them; a test gives its own.
  @visibleForTesting
  static Future<List<String>> Function() list = runningPrograms;

  @override
  State<ProgramsPicker> createState() => _ProgramsPickerState();
}

class _ProgramsPickerState extends State<ProgramsPicker> {
  // the names, each with the first path it runs from; null: not asked for yet
  List<(String, String)>? _programs;
  bool _reading = false;
  String _query = '';

  Future<void> _read() async {
    setState(() => _reading = true);
    var paths = const <String>[];
    try {
      paths = await ProgramsPicker.list();
    } catch (_) {
      // none can be told: said as an empty list, the field takes a name typed
    }
    if (!mounted) return;
    final names = <String, String>{};
    for (final path in paths) {
      names.putIfAbsent(programName(path), () => path);
    }
    setState(() {
      _reading = false;
      _programs = [for (final MapEntry(:key, :value) in names.entries) (key, value)];
    });
  }

  // Windows knows a program by its name in any case, and by one typed without its .exe (niko's nikoconf/desktop.go)
  static String _key(String program) {
    if (!Platform.isWindows) return program;
    final key = program.toLowerCase();
    return programName(key).contains('.') ? key : '$key.exe';
  }

  List<String> get _lines => widget.text.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).toList();

  void _set((String, String) program, bool on) {
    final (name, path) = program;
    final others = _lines.where((line) => _key(line) != _key(name) && _key(line) != _key(path));
    widget.onChanged([...others, if (on) name].join('\n'));
  }

  @override
  Widget build(BuildContext context) {
    final colors = NikoTheme.of(context);
    final strings = widget.strings;
    final programs = _programs;
    if (programs == null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: NikoTonalButton(label: strings.programsRunning, onPressed: _reading ? null : () => unawaited(_read())),
      );
    }
    final query = _query.trim().toLowerCase();
    final shown = [for (final p in programs) if (p.$2.toLowerCase().contains(query)) p];
    final chosen = _lines.map(_key).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NikoSearchField(label: strings.programsSearch, onChanged: (text) => setState(() => _query = text)),
        const SizedBox(height: NikoSpace.s2),
        if (shown.isEmpty)
          Text(strings.programsNoneFound, style: NikoType.bodySm.style(colors.ink2))
        else
          SizedBox(
            height: 224,
            child: ListView.builder(
              itemCount: shown.length,
              itemBuilder: (context, i) => NikoSwitchRow(
                title: shown[i].$1,
                sub: shown[i].$2,
                on: chosen.contains(_key(shown[i].$1)) || chosen.contains(_key(shown[i].$2)),
                divider: i > 0,
                onChanged: (on) => _set(shown[i], on),
              ),
            ),
          ),
      ],
    );
  }
}
