# 3-minute demo runbook

## 1. Architecture and running resources (30 seconds)

Show:

- `docs/architecture.png`
- DevOps EC2: Jenkins, Prometheus and Grafana
- frontend EC2, backend EC2 and private RDS
- Jenkins latest green infra, frontend and backend builds

## 2. Push-triggered change (90 seconds)

1. Make a small visible frontend text change.
2. Commit and push to the frontend repository.
3. Trigger or wait for Jenkins frontend pipeline.
4. Show the green build and refresh the public frontend URL.

If webhooks are unavailable, use manual or polling trigger and explain that in the demo.

## 3. Monitoring and alert (60 seconds)

1. Open Prometheus targets.
2. Confirm DevOps, frontend and backend targets are UP.
3. Open Grafana BlogFlow Node Monitoring.
4. Stop `prometheus-node-exporter` on the backend EC2.
5. Wait for the `InstanceDown` alert to fire.
6. Restart node_exporter.

## Submission URLs

- Jenkins: `http://47.128.66.77:8080`
- Prometheus: `http://47.128.66.77:9090`
- Grafana: `http://47.128.66.77:3000`
- Frontend: `http://13.212.218.156`
- Backend health: `http://13.213.59.219:8000/health`

These addresses depend on EC2/public-IP and security-group state.
