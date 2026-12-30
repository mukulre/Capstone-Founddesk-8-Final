#!/usr/bin/env bash
# Runs a script on the VM and fails unless the success marker is printed.
# Usage: run-on-vm.sh <script> <marker> [parameters...]
set -euo pipefail
SCRIPT="$1"; MARKER="$2"; shift 2
ARGS=()
if [ "$#" -gt 0 ]; then ARGS=(--parameters "$@"); fi
OUT="$(az vm run-command invoke -g "$RESOURCE_GROUP" -n "$VM_NAME" \
  --command-id RunShellScript --scripts @"$SCRIPT" "${ARGS[@]}" \
  --query 'value[0].message' -o tsv)"
echo "$OUT"
grep -q "$MARKER" <<<"$OUT" || { echo "::error::Marker $MARKER missing"; exit 1; }
