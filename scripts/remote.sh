#!/usr/bin/env bash
set -euo pipefail
MARKER=$1; SCRIPT=$2; shift 2
extra=()
if [ $# -gt 0 ]; then extra=(--parameters "$@"); fi
out=$(az vm run-command invoke -g RG-Birlasoft24 -n "$VM_NAME" --command-id RunShellScript \
  --scripts @"$SCRIPT" "${extra[@]}" --query "value[0].message" -o tsv)
echo "$out"
grep -q "$MARKER" <<<"$out"