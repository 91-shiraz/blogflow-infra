# BlogFlow Infrastructure

Terraform configuration for provisioning BlogFlow infrastructure on AWS.

## Overview

This repository defines the infrastructure-as-code for the BlogFlow environment, including networking, compute, security, and database components. It is designed to be used with CI/CD (Jenkins) and environment-specific variable files.

## Architecture

```mermaid
flowchart TB
    User[User / Browser] --> FE[Frontend EC2
Nginx reverse proxy]
    FE --> BE[Backend EC2
Laravel application]
    BE --> RDS[(RDS MySQL
Private subnet)]

    subgraph AWS[VPC - DEV]
      subgraph Public[Public subnets]
        FE
      end
      subgraph Private[Private subnets]
        BE
        RDS
      end
    end

    DevOps[DevOps EC2
Jenkins / Prometheus / Grafana] -. CI/CD & monitoring .-> FE
    DevOps -. CI/CD & monitoring .-> BE
```

## Repository Structure

- `modules/` - reusable Terraform modules (VPC, security groups, EC2, RDS, IAM, etc.)
- `envs/dev/` - development environment configuration
- `envs/prd/` - production placeholder (not provisioned in this phase)
- `bootstrap/` - remote state/bootstrap resources
- `scripts/` - operational helper scripts (pause/resume)
- `Jenkinsfile` - infrastructure pipeline

## Prerequisites

- Terraform >= 1.5
- AWS CLI configured with appropriate credentials
- Existing EC2 key pair for instance access
- Remote state backend configured (S3) as per environment backend settings

## Usage (Local Validation)

```bash
cd envs/dev
terraform init -backend=false
terraform fmt -check -recursive
TF_VAR_database_password='<set-via-secure-env>' terraform validate
```

## Plan / Apply

Provide sensitive values via environment variables or a secure credential store (never commit secrets).

```bash
cd envs/dev
terraform init
terraform plan -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars
```

## Outputs

The DEV stack exports key values such as frontend/backend addresses, private IPs, and the RDS endpoint. Use `terraform output` in `envs/dev` to retrieve them.

## Operational Notes

- `scripts/pause-dev.sh` and `scripts/resume-dev.sh` stop/start tagged DEV resources to reduce cost without destroying infrastructure.
- Stopping EC2 instances may change public IPs unless Elastic IPs are used; update dependent configuration accordingly.
- RDS may be automatically restarted by AWS after the managed stop window.

## Security

- Do not commit passwords, private keys, or tfvars containing secrets.
- Supply credentials through environment variables or a secrets manager/CI credential store.
