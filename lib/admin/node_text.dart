// A text another machine wrote (a node, a relay, its admin), made safe to show in a line of the window's: the rules of
// the app's RayNode.nodeNote, so that both show the same.

/// A note's length, in characters (code points), as the node bounds it.
const maxNote = 200;

// marks on one character that stay: a stack of them runs over the lines around it
const _maxMarks = 4;

final _space = RegExp(r'^[\s\p{Z}\u0085]$', unicode: true);
final _mark = RegExp(r'^\p{M}$', unicode: true);
// control, format (bidi controls, invisible ones, tags), private use, surrogates
final _dropped = RegExp(r'^[\p{Cc}\p{Cf}\p{Co}\p{Cs}]$', unicode: true);
final _unassigned = RegExp(r'^\p{Cn}$', unicode: true);

bool _drops(int rune, String char) =>
    _dropped.hasMatch(char) || (_unassigned.hasMatch(char) && !(rune >= 0x1F000 && rune <= 0x1FAFF));

/// [raw] in one line, or empty where nothing is left of it: control, format, private use and unassigned characters go,
/// whitespace and line breaks become one space; a joiner stays between two characters, a mark on a character ([_maxMarks]
/// at most), the tags of a subdivision flag whole. More than [max] characters end in «…», never in the middle of one.
String nodeNote(String raw, [int max = maxNote]) {
  final runes = raw.runes.toList();
  final out = <int>[];
  var space = false;
  // a joiner waits for the character after it: before a space, a mark or the end it goes
  var joiner = 0;
  // marks on the last character; -1: none can go on
  var marks = -1;
  // where the last character with what holds to it began: a cut goes back to it
  var boundary = 0;
  var regional = 0;
  var cut = false;
  bool put(int rune) {
    if (out.length >= max) {
      cut = true;
      return false;
    }
    out.add(rune);
    return true;
  }

  for (var i = 0; i < runes.length && !cut; i++) {
    final rune = runes[i];
    // a lone surrogate is no character
    if (rune >= 0xD800 && rune <= 0xDFFF) continue;
    final char = String.fromCharCode(rune);
    if (_space.hasMatch(char)) {
      space = out.isNotEmpty;
      joiner = 0;
      marks = -1;
      regional = 0;
    } else if (rune == 0x200C || rune == 0x200D) {
      if (marks >= 0 && !space && joiner == 0) joiner = rune;
    } else if (_mark.hasMatch(char)) {
      if (marks >= 0 && marks < _maxMarks && joiner == 0 && !space && put(rune)) marks++;
    } else if (!_drops(rune, char)) {
      regional = rune >= 0x1F1E6 && rune <= 0x1F1FF ? regional + 1 : 0;
      // a new character, unless it holds to the last: joined to it, a skin tone, the second of a flag's two letters
      final holds = joiner != 0 || (rune >= 0x1F3FB && rune <= 0x1F3FF) || (regional > 0 && regional.isEven);
      if (!holds) boundary = out.length;
      if (space) {
        if (!put(0x20)) break;
        space = false;
      }
      if (joiner != 0) {
        if (!put(joiner)) break;
        joiner = 0;
      }
      if (!put(rune)) break;
      marks = 0;
      // a subdivision flag: U+1F3F4, its tags and their end, whole or without the tags
      if (rune == 0x1F3F4) {
        var j = i + 1;
        while (j < runes.length && runes[j] >= 0xE0020 && runes[j] <= 0xE007E) {
          j++;
        }
        if (j > i + 1 && j < runes.length && runes[j] == 0xE007F) {
          if (out.length + j - i > max) {
            cut = true;
            break;
          }
          out.addAll(runes.getRange(i + 1, j + 1));
          i = j;
        }
      }
    }
  }
  if (cut) out.length = boundary;
  final text = String.fromCharCodes(out).trim();
  return cut && text.isNotEmpty ? '$text…' : text;
}

/// [text] in an isolate of its own direction.
String isolated(String text) => '\u2068$text\u2069';

/// Release versions («1.5.0», «v1.5.1-beta.2») compared: a pre-release is below its release, numbers compare as numbers.
int compareVersions(String a, String b) {
  (List<int>, List<String>) split(String version) {
    var v = version.trim();
    if (v.startsWith('v')) v = v.substring(1);
    v = v.split('+').first;
    final dash = v.indexOf('-');
    final core = dash < 0 ? v : v.substring(0, dash);
    return (
      [for (final part in core.split('.')) int.tryParse(part) ?? 0],
      dash < 0 ? const [] : v.substring(dash + 1).split('.').where((p) => p.isNotEmpty).toList(),
    );
  }

  final (coreA, preA) = split(a);
  final (coreB, preB) = split(b);
  for (var i = 0; i < coreA.length || i < coreB.length; i++) {
    final diff = (i < coreA.length ? coreA[i] : 0).compareTo(i < coreB.length ? coreB[i] : 0);
    if (diff != 0) return diff;
  }
  if (preA.isEmpty || preB.isEmpty) return preB.length.compareTo(preA.length);
  for (var i = 0; i < preA.length && i < preB.length; i++) {
    final x = int.tryParse(preA[i]), y = int.tryParse(preB[i]);
    final diff = switch ((x, y)) {
      (final x?, final y?) => x.compareTo(y),
      (_?, null) => -1,
      (null, _?) => 1,
      _ => preA[i].compareTo(preB[i]),
    };
    if (diff != 0) return diff;
  }
  return preA.length.compareTo(preB.length);
}

bool isNewerVersion(String remote, String current) => compareVersions(remote, current) > 0;
