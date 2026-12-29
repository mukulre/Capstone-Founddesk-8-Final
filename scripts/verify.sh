#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-http://127.0.0.1}"

echo "Checking Nginx service..."
systemctl is-active --quiet nginx

echo "Checking application..."
curl --fail --silent --show-error "$BASE_URL/" > /dev/null

echo "Checking health endpoint..."
curl --fail --silent --show-error \
    "$BASE_URL/health.json" > /dev/null

echo "Checking version endpoint..."
curl --fail --silent --show-error \
    "$BASE_URL/version.json" > /dev/null

echo "Checking core assets..."
curl --fail --silent --show-error \
    "$BASE_URL/app.js" > /dev/null

curl --fail --silent --show-error \
    "$BASE_URL/items.js" > /dev/null

curl --fail --silent --show-error \
    "$BASE_URL/styles.css" > /dev/null

echo "FOUNDDESK_SMOKE_SUCCESS"