#!/usr/bin/env bash
# Runs on the VM. Deploys, or rolls back to, an exact retained artifact.
# Usage: deploy.sh <storage-account> <container> <artifact.zip> <vm-identity-client-id>
set -euo pipefail
ACCOUNT="$1"; CONTAINER="$2"; ZIP="$3"; CLIENT_ID="$4"
[[ "$ZIP" =~ ^founddesk-[0-9]+\.[0-9]+\.[0-9]+-[0-9]+-[0-9a-f]{12}\.zip$ ]] || { echo "Invalid artifact name"; exit 1; }

export HOME=/root
AZURE_CONFIG_DIR="$(mktemp -d)"
export AZURE_CONFIG_DIR
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK" "$AZURE_CONFIG_DIR"' EXIT

az login --identity --client-id "$CLIENT_ID" -o none
for f in "$ZIP" "$ZIP.sha256"; do
  az storage blob download --auth-mode login --account-name "$ACCOUNT" \
    --container-name "$CONTAINER" --name "$f" --file "$WORK/$f" --no-progress -o none
done
(cd "$WORK" && sha256sum -c "$ZIP.sha256")

RELEASES=/opt/founddesk/releases
CURRENT=/opt/founddesk/current
NEW="$RELEASES/${ZIP%.zip}"
BUILD="${ZIP%.zip}"; BUILD="${BUILD#founddesk-*-}"

if [ ! -d "$NEW" ]; then
  rm -rf "$NEW.tmp"; mkdir -p "$NEW.tmp"
  unzip -q "$WORK/$ZIP" -d "$NEW.tmp"
  chmod -R a+rX "$NEW.tmp"
  mv "$NEW.tmp" "$NEW"
fi

PREVIOUS=""
if [ -L "$CURRENT" ]; then PREVIOUS="$(readlink "$CURRENT")"; fi
activate() { ln -sfn "$1" "$CURRENT.new"; mv -T "$CURRENT.new" "$CURRENT"; }

activate "$NEW"
if founddesk-verify "$BUILD"; then
  echo "$(date -u +%FT%TZ) $ZIP" >> /opt/founddesk/shared/deployments.log
  echo "FOUNDDESK_DEPLOY_SUCCESS build=$BUILD at=$(date -u +%FT%TZ)"
else
  echo "Smoke test FAILED"
  if [ -n "$PREVIOUS" ]; then
    activate "$PREVIOUS"
    founddesk-verify && echo "RESTORED previous release $PREVIOUS"
  fi
  exit 1
fi
