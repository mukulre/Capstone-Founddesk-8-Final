#!/usr/bin/env bash
set -euo pipefail
trap 'echo "FAILED exit $?: $BASH_COMMAND" >&2' ERR
export DEBIAN_FRONTEND=noninteractive HOME=/root
cloud-init status --wait || echo "cloud-init exit code: $?"
apt-get update
apt-get install -y nginx unzip curl ca-certificates gpg prometheus prometheus-node-exporter prometheus-blackbox-exporter
command -v az >/dev/null || curl -sL https://aka.ms/InstallAzureCLIDeb | bash

mkdir -p /etc/apt/keyrings /opt/founddesk/releases
curl -fsSL https://apt.grafana.com/gpg.key | gpg --dearmor --yes -o /etc/apt/keyrings/grafana.gpg
echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://apt.grafana.com stable main" > /etc/apt/sources.list.d/grafana.list
apt-get update
apt-get install -y grafana

cat > /etc/nginx/sites-available/founddesk <<'EOF'
server {
  listen 127.0.0.1:80;
  root /opt/founddesk/current;
  index index.html;
  location / { try_files $uri $uri/ =404; }
}
EOF
ln -sfn /etc/nginx/sites-available/founddesk /etc/nginx/sites-enabled/founddesk
rm -f /etc/nginx/sites-enabled/default

cp /tmp/founddesk-bootstrap/{prometheus.yml,alerts.yml,blackbox.yml} /etc/prometheus/
promtool check config /etc/prometheus/prometheus.yml

echo 'ARGS="--web.listen-address=127.0.0.1:9090"' > /etc/default/prometheus
echo 'ARGS="--web.listen-address=127.0.0.1:9100"' > /etc/default/prometheus-node-exporter
echo 'ARGS="--config.file=/etc/prometheus/blackbox.yml --web.listen-address=127.0.0.1:9115"' > /etc/default/prometheus-blackbox-exporter
grep -q GF_SERVER_HTTP_ADDR /etc/default/grafana-server || echo 'GF_SERVER_HTTP_ADDR=127.0.0.1' >> /etc/default/grafana-server

mkdir -p /etc/grafana/provisioning/datasources /etc/grafana/provisioning/dashboards /var/lib/grafana/dashboards
printf '%s\n' 'apiVersion: 1' 'datasources:' '  - {name: Prometheus, uid: prom, type: prometheus, access: proxy, url: "http://127.0.0.1:9090", isDefault: true}' > /etc/grafana/provisioning/datasources/founddesk.yml
printf '%s\n' 'apiVersion: 1' 'providers:' '  - {name: founddesk, type: file, options: {path: /var/lib/grafana/dashboards}}' > /etc/grafana/provisioning/dashboards/founddesk.yml
cp /tmp/founddesk-bootstrap/founddesk-dashboard.json /var/lib/grafana/dashboards/

nginx -t
for s in nginx prometheus prometheus-node-exporter prometheus-blackbox-exporter grafana-server; do
  systemctl enable "$s"
  systemctl restart "$s"
  systemctl is-active --quiet "$s"
done
echo FOUNDDESK_BOOTSTRAP_SUCCESS