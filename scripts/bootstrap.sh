#!/usr/bin/env bash
# Idempotent VM setup. The pipeline unpacks monitoring files into $SRC first.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run as root"; exit 1; }
SRC=/tmp/founddesk-bootstrap
LOG=/var/log/founddesk-bootstrap.log
exec 3>&1 >>"$LOG" 2>&1
trap 'echo "BOOTSTRAP FAILED line $LINENO" >&3; tail -n 25 "$LOG" >&3' ERR
export DEBIAN_FRONTEND=noninteractive HOME=/root
APT="apt-get -o DPkg::Lock::Timeout=600"

cloud-init status --wait || true
$APT update
$APT install -y nginx unzip curl ca-certificates gnupg \
  prometheus prometheus-node-exporter prometheus-blackbox-exporter
command -v az >/dev/null || curl -fsSL https://aka.ms/InstallAzureCLIDeb | bash
mkdir -p /etc/apt/keyrings
curl -fsSL https://apt.grafana.com/gpg-full.key -o /etc/apt/keyrings/grafana.asc
chmod 644 /etc/apt/keyrings/grafana.asc
echo "deb [signed-by=/etc/apt/keyrings/grafana.asc] https://apt.grafana.com stable main" > /etc/apt/sources.list.d/grafana.list
$APT update
$APT install -y grafana

mkdir -p /opt/founddesk/releases /opt/founddesk/shared
install -m 755 "$SRC/verify.sh" /usr/local/bin/founddesk-verify

cat > /etc/nginx/sites-available/founddesk <<'NGINX'
server {
    listen 127.0.0.1:80;
    server_name localhost;
    root /opt/founddesk/current;
    index index.html;
    location / { try_files $uri $uri/ =404; }
    location = /health.json  { default_type application/json; add_header Cache-Control "no-store"; }
    location = /version.json { default_type application/json; add_header Cache-Control "no-store"; }
}
NGINX
ln -sfn /etc/nginx/sites-available/founddesk /etc/nginx/sites-enabled/founddesk
rm -f /etc/nginx/sites-enabled/default
nginx -t

install -m 644 "$SRC/prometheus.yml" "$SRC/alerts.yml" "$SRC/blackbox.yml" /etc/prometheus/
echo 'ARGS="--web.listen-address=127.0.0.1:9090"' > /etc/default/prometheus
echo 'ARGS="--web.listen-address=127.0.0.1:9100"' > /etc/default/prometheus-node-exporter
echo 'ARGS="--config.file=/etc/prometheus/blackbox.yml --web.listen-address=127.0.0.1:9115"' > /etc/default/prometheus-blackbox-exporter
promtool check config /etc/prometheus/prometheus.yml

sed -i '/^GF_SERVER_HTTP_ADDR=/d' /etc/default/grafana-server
echo 'GF_SERVER_HTTP_ADDR=127.0.0.1' >> /etc/default/grafana-server
mkdir -p /var/lib/grafana/dashboards
install -m 644 "$SRC/founddesk-dashboard.json" /var/lib/grafana/dashboards/
cat > /etc/grafana/provisioning/datasources/founddesk.yml <<'YML'
apiVersion: 1
datasources:
  - name: Prometheus
    uid: prom
    type: prometheus
    access: proxy
    url: http://127.0.0.1:9090
    isDefault: true
YML
cat > /etc/grafana/provisioning/dashboards/founddesk.yml <<'YML'
apiVersion: 1
providers:
  - name: founddesk
    type: file
    options:
      path: /var/lib/grafana/dashboards
YML

SERVICES="nginx prometheus prometheus-node-exporter prometheus-blackbox-exporter grafana-server"
systemctl daemon-reload
systemctl enable $SERVICES
systemctl restart $SERVICES
sleep 15
systemctl is-active $SERVICES
ss -ltn >&3
echo "FOUNDDESK_BOOTSTRAP_SUCCESS" >&3
