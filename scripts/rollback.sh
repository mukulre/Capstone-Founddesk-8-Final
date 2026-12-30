#!/usr/bin/env bash
# Starts the protected rollback in GitHub Actions (needs GitHub CLI).
# Usage: scripts/rollback.sh founddesk-<version>-<run>-<commit>.zip
set -euo pipefail
gh workflow run ci-cd.yml --ref main -f action=deploy-retained -f artifact="$1"
