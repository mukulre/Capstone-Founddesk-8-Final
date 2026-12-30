#!/usr/bin/env bash
# Usage: verify.sh [expected-build]
set -euo pipefail
BUILD="${1:-}"
BASE="http://127.0.0.1"
systemctl is-active --quiet nginx
for path in / /health.json /version.json /app.js /items.js /styles.css; do
  curl --fail --silent --show-error --retry 3 --retry-delay 2 "$BASE$path" >/dev/null
  echo "200 $path"
done
VERSION_JSON="$(curl --fail --silent "$BASE/version.json")"
echo "$VERSION_JSON"
if [ -n "$BUILD" ]; then
  grep -Fq "\"build\": \"$BUILD\"" <<<"$VERSION_JSON" || { echo "Wrong build, expected $BUILD"; exit 1; }
fi
echo "FOUNDDESK_SMOKE_SUCCESS"
