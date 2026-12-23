#!/usr/bin/env bash
# The Debian package of Niko for the computer: the window, the service nikod with its unit, nikoctl.
#
#   packaging/linux/build_deb.sh WINDOW DAEMON OUTPUT_DIR
#
# WINDOW: the window's release bundle (build/linux/x64/release/bundle). DAEMON: a directory with nikod and libcronet.so
# (naive's library, which nikod loads from beside itself), nikoctl, slipstream-client (which nikod runs beside the
# core) and NOTICE.chromium.txt. Everything goes into /usr/lib/niko, root's; the user's side is the menu entry and
# /usr/bin/niko, /usr/bin/nikoctl. The version is pubspec.yaml's.
#
# Needs dpkg-dev (dpkg-shlibdeps names the packages of the libraries the programs are linked to, as this system has
# them: the package is for this Debian or Ubuntu release and newer). Nothing here needs root.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
window=$(cd "$1" && pwd)
daemon=$(cd "$2" && pwd)
mkdir -p "$3"
output=$(cd "$3" && pwd)

version=$(sed -n 's/^version: *\([0-9][0-9.]*\)\(+.*\)\{0,1\}$/\1/p' "$root/pubspec.yaml")
[ -n "$version" ] || { echo "no version in pubspec.yaml" >&2; exit 1; }
arch=amd64
SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(git -C "$root" log -1 --format=%ct)}
export SOURCE_DATE_EPOCH

for file in "$window/niko" "$window/lib" "$window/data" "$daemon/nikod" "$daemon/libcronet.so" "$daemon/nikoctl" \
  "$daemon/slipstream-client" "$daemon/NOTICE.chromium.txt"; do
  [ -e "$file" ] || { echo "not there: $file" >&2; exit 1; }
done

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# dpkg-shlibdeps wants a source tree's debian/control, and the package's tree under debian/
pkg="$work/debian/niko"
lib="$pkg/usr/lib/niko"
install -d -m 0755 "$pkg/DEBIAN" "$lib" "$pkg/usr/bin" "$pkg/usr/share/doc/niko"

cp -R "$window/lib" "$window/data" "$lib/"
install -m 0755 "$window/niko" "$daemon/nikod" "$daemon/nikoctl" "$daemon/slipstream-client" "$lib/"
install -m 0644 "$daemon/libcronet.so" "$lib/"
ln -s ../lib/niko/niko "$pkg/usr/bin/niko"
ln -s ../lib/niko/nikoctl "$pkg/usr/bin/nikoctl"

install -D -m 0644 "$here/niko-daemon.service" "$pkg/usr/lib/systemd/system/niko-daemon.service"
install -D -m 0644 "$here/io.niko.daemon.policy" "$pkg/usr/share/polkit-1/actions/io.niko.daemon.policy"
install -D -m 0644 "$here/io.niko.niko_desktop.desktop" "$pkg/usr/share/applications/io.niko.niko_desktop.desktop"
for size in 48 128 256; do
  install -D -m 0644 "$here/icons/$size.png" \
    "$pkg/usr/share/icons/hicolor/${size}x$size/apps/io.niko.niko_desktop.png"
done
install -m 0644 "$root/LICENSE" "$pkg/usr/share/doc/niko/copyright"
install -m 0644 "$daemon/NOTICE.chromium.txt" "$root/fonts/OFL.txt" "$pkg/usr/share/doc/niko/"

# the modes whatever the sources had: nothing for a group or others to write, no set-user-ID
find "$pkg/usr" -type d -exec chmod 0755 {} +
find "$lib/lib" "$lib/data" -type f -exec chmod 0644 {} +

cat > "$work/debian/control" << EOF
Source: niko
Maintainer: arngory <arngory@users.noreply.github.com>

Package: niko
Architecture: $arch
EOF
elf=("$lib/niko" "$lib/nikod" "$lib/libcronet.so")
while IFS= read -r file; do elf+=("$file"); done < <(find "$lib/lib" -name '*.so' | sort)
depends=$(cd "$work" && dpkg-shlibdeps -O --ignore-missing-info -l"$lib/lib" "${elf[@]/#/-e}" | sed -n 's/^shlibs:Depends=//p')
[ -n "$depends" ] || { echo "dpkg-shlibdeps named no package" >&2; exit 1; }

cat > "$pkg/DEBIAN/control" << EOF
Package: niko
Version: $version
Architecture: $arch
Maintainer: arngory <arngory@users.noreply.github.com>
Installed-Size: $(du -sk --apparent-size "$pkg/usr" | cut -f1)
Depends: $depends, systemd
Recommends: polkitd | policykit-1, xdg-utils
Section: net
Priority: optional
Homepage: https://github.com/arngory/niko
Description: VPN client for your own nodes and profiles
 Niko's window and its service. The service (niko-daemon) runs the core and
 keeps each user's profiles and settings; the window shows them and asks.
 nikoctl does the same from a terminal.
EOF
for script in postinst prerm postrm; do install -m 0755 "$here/$script" "$pkg/DEBIAN/$script"; done
(cd "$pkg" && find usr -type f -print0 | sort -z | xargs -0 md5sum) > "$pkg/DEBIAN/md5sums"
chmod 0644 "$pkg/DEBIAN/control" "$pkg/DEBIAN/md5sums"
find "$pkg" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +

deb="$output/niko_${version}_$arch.deb"
dpkg-deb --root-owner-group -Zxz --build "$pkg" "$deb" > /dev/null
echo "$deb"
