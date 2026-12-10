import 'dart:math';

/// The letters and digits of the password made for «Пускать из локальной сети» (D-SET-27), the phone's own
/// (SettingsFragment.ALPHABET): none of the ones alike, l, I, O, 1, 0.
final String lanPasswordAlphabet = String.fromCharCodes([
  for (final (first, last) in const [('a', 'z'), ('A', 'Z'), ('2', '9')])
    for (var c = first.codeUnitAt(0); c <= last.codeUnitAt(0); c++)
      if (!'lIO'.contains(String.fromCharCode(c))) c,
]);

/// How many characters the phone's password has.
const lanPasswordLength = 16;

/// A new password for the local proxy's login, [lanPasswordLength] characters of [lanPasswordAlphabet], each drawn
/// from [random], which is the system's cryptographically secure generator unless a test gives its own.
String newLanPassword([Random? random]) {
  final source = random ?? Random.secure();
  return String.fromCharCodes([
    for (var i = 0; i < lanPasswordLength; i++) lanPasswordAlphabet.codeUnitAt(source.nextInt(lanPasswordAlphabet.length)),
  ]);
}
