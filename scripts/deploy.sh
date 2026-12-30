#!/usr/bin/env bash
set -euo pipefail
export HOME=/root
SA=$1; CLIENT_ID=$2; ZIP=$3
BUILD=${ZIP#founddesk-*-}; BUILD=${BUILD%.zip}
BASE=/opt/founddesk
az login --identity --client-id "$CLIENT_ID" -o none
cd /tmp
for f in "$ZIP" "$ZIP.sha256"; do
  az storage blob download --account-name "$SA" -c artifacts-t08 -n "$f" -f "$f" --auth-mode login -o none
done
sha256sum -c "$ZIP.sha256"
NEW=$BASE/releases/${ZIP%.zip}
mkdir -p "$NEW"
unzip -oq "$ZIP" -d "$NEW"
chmod -R a+rX "$BASE"
OLD=""
if [ -L $BASE/current ]; then OLD=$(readlink -f $BASE/current); fi
switch() { ln -sfn "$1" $BASE/next; mv -Tf $BASE/next $BASE/current; }
check() {
  systemctl is-active --quiet nginx || return 1
  for p in / /health.json /app.js /items.js /styles.css; do
    curl -fsS "http://127.0.0.1$p" >/dev/null || return 1
  done
  curl -fsS http://127.0.0.1/version.json | grep -qF "$1"
}
switch "$NEW"
if check "$BUILD"; then
  echo FOUNDDESK_SMOKE_SUCCESS
  curl -s http://127.0.0.1/version.json
else
  if [ -n "$OLD" ]; then switch "$OLD"; check version && echo ROLLED_BACK; fi
  echo DEPLOY_FAILED
  exit 1
fi