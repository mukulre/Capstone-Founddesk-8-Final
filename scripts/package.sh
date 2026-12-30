#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

VERSION="$(node -p "require('$ROOT/site/version.json').version")"

COMMIT="$(git -C "$ROOT" rev-parse --short=12 HEAD)"

BUILD="${GITHUB_RUN_ID:-local}-${COMMIT}"

ARTIFACT="founddesk-${VERSION}-${BUILD}.zip"

WORKDIR="$(mktemp -d)"

trap 'rm -rf "$WORKDIR"' EXIT

mkdir -p "$WORKDIR/site"

cp -a "$ROOT/site/." "$WORKDIR/site/"

node - "$WORKDIR/site/version.json" "$VERSION" "$BUILD" <<'NODE'
const fs = require("fs");

const [file, version, build] = process.argv.slice(2);

fs.writeFileSync(
    file,
    JSON.stringify({ version, build }, null, 2) + "\n"
);
NODE

mkdir -p "$ROOT/dist"

# Package application files with index.html at ZIP root.
(
    cd "$WORKDIR/site"

    zip -q -r "$ROOT/dist/$ARTIFACT" \
        index.html \
        app.js \
        items.js \
        styles.css \
        health.json \
        version.json
)

# Verify required files are present.
unzip -Z1 "$ROOT/dist/$ARTIFACT" | grep -Fx "index.html"
unzip -Z1 "$ROOT/dist/$ARTIFACT" | grep -Fx "version.json"

# Generate SHA-256 checksum.
(
    cd "$ROOT/dist"
    sha256sum "$ARTIFACT" > "$ARTIFACT.sha256"
)

echo "ARTIFACT=$ARTIFACT"
echo "BUILD=$BUILD"
echo "FOUNDDESK_PACKAGE_SUCCESS"