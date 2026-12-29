#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "Run this script as root."
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y nginx unzip curl ca-certificates

mkdir -p /opt/founddesk/releases
mkdir -p /opt/founddesk/shared

cat > /etc/nginx/sites-available/founddesk <<'NGINX'
server {
    listen 127.0.0.1:80;
    server_name localhost;

    root /opt/founddesk/current;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    location = /health.json {
        default_type application/json;
        add_header Cache-Control "no-store";
    }

    location = /version.json {
        default_type application/json;
        add_header Cache-Control "no-store";
    }
}
NGINX

ln -sfn /etc/nginx/sites-available/founddesk \
    /etc/nginx/sites-enabled/founddesk

rm -f /etc/nginx/sites-enabled/default

nginx -t

systemctl enable nginx
systemctl restart nginx

echo "FoundDesk Nginx bootstrap completed."