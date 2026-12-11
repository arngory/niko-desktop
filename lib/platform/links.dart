import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Niko's own links that the window opens when the system hands them over («Открывать ссылки Niko в этом окне»): the
/// schemes Android's Niko opens (its AndroidManifest) and no other desktop client claims.
///
/// - `sn`: a profile shared by Niko (`sn://<type>?…`) or a subscription (`sn://subscription?url=…`).
/// - `rcinv1`, `rcinv2`, `rcinv3`: a raycontrol node's invite (the short ones in upper case in a QR code).
///
/// The share links of the protocols (`vless://`, `ss://`, …) and the "add subscription" links of other clients
/// (`clash://`, `hiddify://`, `sing-box://`, `v2rayng://`) are not taken: other clients on the computer have them,
/// and they are pasted into Добавление as before.
const linkSchemes = ['sn', 'rcinv1', 'rcinv2', 'rcinv3'];

/// The longest link taken from the system, in UTF-16 code units: the runners cap the bytes at the same number.
const maxLinkLength = 64 * 1024;

/// The largest file of links the Add screen reads (1 MiB).
const maxLinksFileBytes = 1024 * 1024;

/// The largest file the Add screen sends the daemon whole (a .zip, a .conf, a Clash config): 4 MiB, the daemon's
/// limit of an input, less what the message carries beside it.
const maxImportFileBytes = 4 * 1024 * 1024 - 16 * 1024;

/// The extensions of the files the Add screen sends the daemon whole, to read as the app reads a file (a .zip entry
/// by entry); a .txt is read into the field as links.
const importFileExtensions = ['zip', 'conf', 'yaml', 'yml', 'json'];

final _scheme = RegExp(r'^([A-Za-z][A-Za-z0-9+.-]*):');
final _control = RegExp(r'[\x00-\x1f\x7f]');

/// The scheme of [text] in lower case, as RFC 3986 has it (a letter, then letters, digits, `+`, `-`, `.`, then `:`);
/// null where it starts with none.
String? linkScheme(String text) => _scheme.firstMatch(text)?.group(1)?.toLowerCase();

/// [raw] as the window takes a link the system handed over, or null: a string of at most [maxLinkLength] (after
/// trimming), with no control character (a line break would make it several links), of one of [linkSchemes]. What is
/// taken is only shown in Добавление: nothing is imported until the user presses Add.
String? acceptLink(Object? raw) {
  if (raw is! String || raw.length > maxLinkLength) return null;
  final link = raw.trim();
  if (link.isEmpty || _control.hasMatch(link)) return null;
  final scheme = linkScheme(link);
  if (scheme == null || !linkSchemes.contains(scheme)) return null;
  return link;
}

/// The link the window was started with: the first argument that is not an option (`-…`) and that [acceptLink]
/// takes. The system starts the window as `"<exe>" "<link>"` (Windows) or `<exe> %u` (Linux).
String? linkFromArguments(List<String> arguments) {
  for (final argument in arguments) {
    if (argument.startsWith('-')) continue;
    final link = acceptLink(argument);
    if (link != null) return link;
  }
  return null;
}

/// Why a file of links was not read.
enum LinksFileProblem { notAFile, tooLarge, notText }

class LinksFileException implements Exception {
  const LinksFileException(this.problem, {this.cap = maxLinksFileBytes});

  final LinksFileProblem problem;

  /// The most the file could have been, for tooLarge.
  final int cap;

  @override
  String toString() => 'LinksFileException: ${problem.name}';
}

/// The text of the file at [path] for the Add screen: a regular file (a link to one is followed) of at most [cap]
/// bytes, in UTF-8 (a BOM dropped). No more than [cap] + 1 bytes are ever read, whatever the file says its size is.
Future<String> readLinksFile(String path, {int cap = maxLinksFileBytes}) async {
  final bytes = await readFileBytes(path, cap: cap);
  try {
    final text = utf8.decode(bytes);
    return text.startsWith('\uFEFF') ? text.substring(1) : text;
  } on FormatException {
    throw const LinksFileException(LinksFileProblem.notText);
  }
}

/// The bytes of the file at [path]: a regular file (a link to one is followed) of at most [cap] bytes. No more than
/// [cap] + 1 bytes are ever read, whatever the file says its size is.
Future<Uint8List> readFileBytes(String path, {int cap = maxImportFileBytes}) async {
  if (FileSystemEntity.typeSync(path) != FileSystemEntityType.file) {
    throw const LinksFileException(LinksFileProblem.notAFile);
  }
  final file = await File(path).open();
  final bytes = BytesBuilder(copy: false);
  try {
    if (await file.length() > cap) throw LinksFileException(LinksFileProblem.tooLarge, cap: cap);
    // read in parts until the end or one byte past the cap: a file that grew since is refused too
    while (bytes.length <= cap) {
      final part = await file.read(cap + 1 - bytes.length);
      if (part.isEmpty) break;
      bytes.add(part);
    }
  } finally {
    await file.close();
  }
  if (bytes.length > cap) throw LinksFileException(LinksFileProblem.tooLarge, cap: cap);
  return bytes.takeBytes();
}

/// Whether the file at [path] goes to the daemon whole (importFileExtensions), not into the field.
bool isImportFile(String path) {
  final name = fileName(path).toLowerCase();
  final dot = name.lastIndexOf('.');
  return dot >= 0 && importFileExtensions.contains(name.substring(dot + 1));
}

/// The last element of [path], on either system's separators.
String fileName(String path) => path.split(RegExp(r'[\\/]')).last;
