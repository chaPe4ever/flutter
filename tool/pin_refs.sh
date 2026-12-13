#!/usr/bin/env bash
set -euo pipefail

repo_url="https://github.com/chaPe4ever/flutter"
root="$(cd "$(dirname "$0")/.." && pwd)"

if [[ $# -ne 1 || -z "$1" ]]; then
  echo "usage: tool/pin_refs.sh <ref>   (develop while working, vX.Y.Z on a release commit)" >&2
  exit 64
fi
ref="$1"

changed=0
while IFS= read -r pubspec; do
  if python3 - "$pubspec" "$repo_url" "$ref" <<'PY'
import re, sys
path, url, ref = sys.argv[1:4]
text = open(path).read()
pattern = re.compile(r"(url: " + re.escape(url) + r"\n(?:[ \t]*#[^\n]*\n)?[ \t]*ref: )\S+")
updated = pattern.sub(lambda m: m.group(1) + ref, text)
if updated == text:
    sys.exit(1)
open(path, "w").write(updated)
PY
  then
    changed=$((changed + 1))
  fi
done < <(find "$root/pkg" "$root/builders" -name pubspec.yaml -not -path "*/.dart_tool/*")

echo "pinned internal shared-package refs to '$ref' in $changed pubspec(s)"
