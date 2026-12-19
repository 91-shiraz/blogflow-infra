# BlogFlow DEV architecture

```mermaid
flowchart LR
    Developer[Developer] -->|git push| GitHub[Four GitHub repositories]
    GitHub -->|webhook/poll| Jenkins[Jenkins on DevOps EC2]
    Jenkins -->|Terraform| AWS[AWS VPC]
    Jenkins -->|SSH deploy| Frontend[Frontend EC2 / Nginx]
    Jenkins -->|SSH deploy| Backend[Backend EC2 / Laravel Blade]
    Frontend -->|HTTP| Backend
    Backend -->|MySQL| RDS[(Private RDS)]
    Prometheus[Prometheus] -->|scrape| NodeExporters[node_exporter]
    Grafana[Grafana] --> Prometheus
```

## DEV resources

- One DevOps EC2 running Jenkins, Prometheus and Grafana
- One public frontend EC2 running Nginx
- One public backend EC2 running the Laravel/Blade monolith
- Private RDS in private subnets
- node_exporter on DevOps, frontend and backend EC2s

The frontend repo for this monolithic application contains Nginx reverse-proxy configuration.
The Laravel/Blade UI and application are deployed from the backend repository.
This adaptation should be confirmed by the instructor for strict RFP frontend/backend repository interpretation.
