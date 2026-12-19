# Monitoring verification

## Prometheus

Verified live Prometheus targets:

| Target | Job | Result |
|---|---|---|
| `127.0.0.1:9090` | prometheus | UP |
| `127.0.0.1:9100` | node | UP |
| `13.212.218.156:9100` | node | UP |
| `13.213.59.219:9100` | node | UP |

Alert rule: `InstanceDown` in `blogflow-node-alerts`.

Alert demonstration:

1. backend `prometheus-node-exporter` was stopped;
2. after more than one minute Prometheus reported
   `13.213.59.219:9100` in `firing` state;
3. node_exporter was restarted.

## Grafana

- Prometheus datasource provisioned and API verified
- `BlogFlow Node Monitoring` dashboard provisioned and live-exported
- Grafana API health: HTTP 200
- Grafana datasource API: HTTP 200
- Grafana dashboard API/search: verified

The Grafana administrator password is not stored in Git. Retrieve it on the
DevOps EC2 as the administrator:

```bash
sudo cat /root/grafana-admin-password
```
