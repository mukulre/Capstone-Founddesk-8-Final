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

cat > /etc/prometheus/blackbox.yml <<'EOF'
modules:
  http_2xx:
    prober: http
    timeout: 5s
    http:
      preferred_ip_protocol: ip4
EOF

cat > /etc/prometheus/alerts.yml <<'EOF'
groups:
- name: founddesk
  rules:
  - alert: FoundDeskDown
    expr: probe_success{job="founddesk-http"} == 0
    for: 1m
  - alert: FoundDeskScrapeMissing
    expr: absent(probe_success{job="founddesk-http"})
    for: 1m
EOF

cat > /etc/prometheus/prometheus.yml <<'EOF'
global:
  scrape_interval: 15s
rule_files:
  - /etc/prometheus/alerts.yml
scrape_configs:
  - job_name: node
    static_configs: [{targets: ['127.0.0.1:9100']}]
  - job_name: founddesk-http
    metrics_path: /probe
    params: {module: [http_2xx]}
    static_configs: [{targets: ['http://127.0.0.1/health.json']}]
    relabel_configs:
      - {source_labels: [__address__], target_label: __param_target}
      - {source_labels: [__param_target], target_label: instance}
      - {target_label: __address__, replacement: '127.0.0.1:9115'}
EOF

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