"""The hosted Dart packages of pubspec.lock, each archive by its lock's SHA-256: dart-packages.py LOCK OUT_DIR"""
import hashlib
import pathlib
import re
import sys
import urllib.request

lock, out = pathlib.Path(sys.argv[1]).read_text(), pathlib.Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
count = 0
for block in re.split(r"\n  (?=\w+:\n)", lock.split("\npackages:\n", 1)[1]):
    if re.search(r"^    source: hosted$", block, re.M) is None:
        continue
    name = re.search(r"^      name: (\w+)$", block, re.M)[1]
    want = re.search(r'^      sha256: "?([0-9a-f]{64})"?$', block, re.M)[1]
    url = re.search(r'^      url: "?(https://pub\.dev)"?$', block, re.M)[1]
    version = re.search(r'^    version: "([0-9A-Za-z.+-]+)"$', block, re.M)[1]
    with urllib.request.urlopen(f"{url}/api/archives/{name}-{version}.tar.gz", timeout=60) as answer:
        data = answer.read()
    have = hashlib.sha256(data).hexdigest()
    if have != want:
        sys.exit(f"::error::{name} {version}: {have}, pubspec.lock says {want}")
    (out / f"{name}-{version}.tar.gz").write_bytes(data)
    count += 1
print(f"{count} Dart packages")
if not count:
    sys.exit("::error::no hosted packages in pubspec.lock")
