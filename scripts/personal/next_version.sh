#!/usr/bin/env bash
# Print the next personal version: one more than the newest X.Y.*-splady tag.
# The local script and the cloud workflow share this, so their numbers never go back.
#   next_version.sh <remote or URL>
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
base="$(sed -n 's/^version = //p' "$root/platformio.ini" | head -n1)"
[[ "$base" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Unexpected version '$base' in platformio.ini" >&2; exit 1; }
series="${base%.*}"
tags="$(git ls-remote --tags --refs "$1" "refs/tags/${series}.*-splady")"
last="$(sed -nE "s#^.*refs/tags/${series//./\\.}\.([0-9]+)-splady\$#\1#p" <<<"$tags" | sort -n | tail -n1)"
last="${last:-100}"
echo "${series}.$((last + 1))-splady"
