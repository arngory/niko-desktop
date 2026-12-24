#!/bin/bash
# The release's Corresponding Source (GPL-3.0, section 6), niko-desktop-<tag>-sources.tar.zst:
#   niko-desktop/   the window's tree at the release's commit
#   dart-packages/  the Dart packages it is built with, as pubspec.lock has them
#   daemon/         the daemon's sources: Niko, the core, their Go modules, the slipstream client, by Niko's own script
#   SOURCES.md      what each part is and at which commit
# Run in the folder that holds niko-desktop/ and niko/ (.github/scripts/niko.sh). Nothing of what it fetches runs but
# Niko's script at the pin.
#   release-sources.sh TAG OUT_DIR
set -euo pipefail
tag=$1
mkdir -p "$2"
out=$(cd "$2" && pwd)
name="niko-desktop-$tag-sources"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
dst="$work/$name"
mkdir -p "$dst/daemon"
commit=$(git -C niko-desktop rev-parse HEAD)
niko=$(git -C niko rev-parse HEAD)
git -C niko-desktop archive --format=tar --prefix=niko-desktop/ "$commit" | tar -x -C "$dst"
python3 -I niko-desktop/.github/scripts/dart-packages.py niko-desktop/pubspec.lock "$dst/dart-packages"
(cd niko && .github/scripts/release-sources.sh "${niko:0:7}" "$dst/daemon")
flutter=$(sed -n 's/^ *FLUTTER_VERSION: "\(.*\)"$/\1/p' niko-desktop/.github/workflows/ci.yml | head -1)
flutter_commit=$(sed -n 's/^ *FLUTTER_COMMIT: \([0-9a-f]*\)$/\1/p' niko-desktop/.github/workflows/ci.yml | head -1)
[ -n "$flutter" ] && [ -n "$flutter_commit" ] || { echo "::error::no Flutter version in ci.yml"; exit 1; }
cat > "$dst/SOURCES.md" <<END
# Niko for the computer $tag: the sources

The Corresponding Source of the packages of this release (GPL-3.0, section 6). How to build:
\`niko-desktop/.github/workflows/ci.yml\` and \`niko-desktop/packaging/\`.

| Folder | What | From |
|---|---|---|
| \`niko-desktop/\` | the window and the packages' scripts | https://github.com/arngory/niko-desktop at \`$commit\` |
| \`dart-packages/\` | the Dart packages of \`pubspec.lock\`, by its hashes | https://pub.dev |
| \`daemon/\` | the daemon and nikoctl: Niko, the core, their Go modules, the slipstream client (\`SOURCES.md\` in the archive) | https://github.com/arngory/niko at \`$niko\` |

Not here: Flutter $flutter, whose engine the window carries built (https://github.com/flutter/flutter at
\`$flutter_commit\`, BSD).
END
tar --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$(git -C niko-desktop log -1 --format=%ct "$commit")" \
  -C "$work" -cf - "$name" | zstd -q -T0 -10 -o "$out/$name.tar.zst"
ls -la "$out/$name.tar.zst"
