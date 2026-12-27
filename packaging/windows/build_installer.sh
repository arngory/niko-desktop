#!/usr/bin/env bash
# Niko's installer for Windows, on Linux: the window's and the daemon's programs signed, laid out as the daemon wants
# them (<installation>\niko.exe, <installation>\resources\daemon\niko-daemon.exe), packed by NSIS (niko.nsi), the
# uninstaller and the installer signed.
#
#   NIKO_SIGN_CERT=cert.pem NIKO_SIGN_KEY=key.pem packaging/windows/build_installer.sh WINDOW DAEMON OUTPUT_DIR
#
# WINDOW: the window's release build (build/windows/x64/runner/Release). DAEMON: a directory with nikod.exe,
# libcronet.dll and NOTICE.chromium.txt of windows/amd64. The version is pubspec.yaml's.
#
# The certificate: one for all of it, or the daemon takes neither the window nor an update (the core's fork:
# experimental/boxdd/authenticode_windows.go compares the certificates byte by byte); the project's own, self-signed,
# with the extended key usage codeSigning; not the update's proof of origin, which is SHA256SUMS' signature. Its key is
# read from the file by osslsigncode alone: never an argument.
#
# NIKO_SETUP_DAEMON: another nikod.exe for the installer's own use of the daemon's commands than the one it installs. For
# the test's version whose service does not start (ci.yml).
#
# Needs NSIS 3.11 or newer (niko.nsi says why) and osslsigncode: Debian 13 has both. MAKENSIS, OSSLSIGNCODE: other ones.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
makensis=${MAKENSIS:-makensis}
osslsigncode=${OSSLSIGNCODE:-osslsigncode}

# what niko.nsi calls for the uninstaller: build_installer.sh --sign FILE
sign() {
  "$osslsigncode" sign -h sha256 -certs "$NIKO_SIGN_CERT" -key "$NIKO_SIGN_KEY" -n Niko \
    -i https://github.com/arngory/niko -in "$1" -out "$1.signed" > /dev/null
  mv -f "$1.signed" "$1"
}
: "${NIKO_SIGN_CERT:?the certificate (PEM) to sign with}" "${NIKO_SIGN_KEY:?its key (PEM)}"
if [ "$1" = --sign ]; then sign "$2"; exit; fi

window=$(cd "$1" && pwd)
daemon=$(cd "$2" && pwd)
mkdir -p "$3"
output=$(cd "$3" && pwd)
NIKO_SIGN_CERT=$(realpath "$NIKO_SIGN_CERT")
NIKO_SIGN_KEY=$(realpath "$NIKO_SIGN_KEY")
export NIKO_SIGN_CERT NIKO_SIGN_KEY

version=$(sed -n 's/^version: *\([0-9]*\.[0-9]*\.[0-9]*\)\(+.*\)\{0,1\}$/\1/p' "$root/pubspec.yaml")
[ -n "$version" ] || { echo "no version of three numbers in pubspec.yaml" >&2; exit 1; }
nsis=$("$makensis" -VERSION | sed 's/^v//; s/-.*//')
[ "$(printf '%s\n' 3.11 "$nsis" | sort -V | head -1)" = 3.11 ] || { echo "NSIS $nsis: 3.11 or newer is needed" >&2; exit 1; }

# the Visual C++ runtime beside the window (windows/CMakeLists.txt puts it there): not every Windows has it
for file in "$window/niko.exe" "$window/flutter_windows.dll" "$window/data/app.so" "$window/msvcp140.dll" \
  "$window/vcruntime140.dll" "$window/vcruntime140_1.dll" "$daemon/nikod.exe" "$daemon/libcronet.dll" \
  "$daemon/NOTICE.chromium.txt"; do
  [ -f "$file" ] || { echo "not there: $file" >&2; exit 1; }
done

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
tree="$work/Niko"
mkdir -p "$tree/resources/daemon"
cp -R "$window/data" "$tree/"
cp "$window"/*.exe "$window"/*.dll "$tree/"
cp "$daemon/nikod.exe" "$tree/resources/daemon/niko-daemon.exe"
cp "$daemon/libcronet.dll" "$tree/resources/daemon/"
cp "$root/LICENSE" "$tree/LICENSE.txt"
cp "$daemon/NOTICE.chromium.txt" "$tree/"
if find "$tree" -type l | grep -q .; then echo "a link in the tree: the daemon refuses such an installation" >&2; exit 1; fi

sign "$tree/niko.exe"
sign "$tree/resources/daemon/niko-daemon.exe"
tool="$tree/resources/daemon/niko-daemon.exe"
if [ -n "${NIKO_SETUP_DAEMON:-}" ]; then
  tool="$work/niko-daemon.exe"
  cp "$NIKO_SETUP_DAEMON" "$tool"
  sign "$tool"
fi
installer="$output/Niko-$version-x64-setup.exe"
"$makensis" -V2 -WX -INPUTCHARSET UTF8 "-DVERSION=$version" "-DSOURCE=$tree" "-DTOOL=$tool" "-DOUTPUT=$installer" \
  "-DICON=$root/windows/runner/resources/app_icon.ico" "-DPICTURES=$here" \
  "-DSIGN=$here/build_installer.sh --sign" "$here/niko.nsi"
sign "$installer"
echo "$installer"
