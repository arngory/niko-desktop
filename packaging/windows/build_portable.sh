#!/bin/bash
# The portable archive for Windows, Niko-<version>-x64-portable.zip: the window with its daemon beside it, laid out as
# the installer lays them out, and the file `portable`, by which the window starts the daemon itself, with the user's
# rights and without the service (lib/daemon/release.dart): the proxy mode alone, no VPN mode. Its settings and profiles
# are in the user's folder, as the installed window's are.
#   build_portable.sh WINDOW DAEMON OUT
#   WINDOW  the release build of the window (ci.yml's artifact niko-window-Windows)
#   DAEMON  the daemon's folder (nikod.exe, libcronet.dll, NOTICE.chromium.txt)
# NIKO_SIGN_CERT and NIKO_SIGN_KEY: PEM files, the certificate the two programs are signed with. Needs osslsigncode, zip.
set -euo pipefail
here=$(cd "$(dirname "$0")/../.." && pwd)
window=$1 daemon=$2 out=$3
: "${NIKO_SIGN_CERT:?}" "${NIKO_SIGN_KEY:?}"
version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' "$here/pubspec.yaml")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "::error::not a version in pubspec.yaml: '$version'"; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
root="$work/Niko-$version"
mkdir -p "$root" "$out"
cp -R "$window/." "$root/"
mkdir -p "$root/resources/daemon"
sign() { # IN OUT
  osslsigncode sign -certs "$NIKO_SIGN_CERT" -key "$NIKO_SIGN_KEY" -h sha256 -n Niko -in "$1" -out "$2" > /dev/null
}
mv "$root/niko.exe" "$work/niko.exe"
sign "$work/niko.exe" "$root/niko.exe"
sign "$daemon/nikod.exe" "$root/resources/daemon/niko-daemon.exe"
cp "$daemon/libcronet.dll" "$daemon/NOTICE.chromium.txt" "$root/resources/daemon/"
cp "$here/LICENSE" "$root/LICENSE.txt"
printf 'Niko without installation: the window starts its daemon itself. Do not delete this file.\r\n' > "$root/portable"
find "$root" -type d -exec chmod 755 {} + -o -type f -exec chmod 644 {} +
(cd "$work" && find "Niko-$version" | LC_ALL=C sort | zip -q -X -@ "$work/portable.zip")
mv "$work/portable.zip" "$out/Niko-$version-x64-portable.zip"
ls -la "$out/Niko-$version-x64-portable.zip"
