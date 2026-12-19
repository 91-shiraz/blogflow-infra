# BlogFlow infrastructure

Terraform provisions the BlogFlow DEV network and application infrastructure.
The DevOps EC2 is provisioned separately by `scripts/create-devops-ec2.sh` using AWS CLI.

## Layout

- `modules/vpc`: VPC, public/private subnets, internet gateway and route tables
- `modules/security-groups`: frontend, backend and RDS security groups
- `modules/ec2`: reusable frontend/backend EC2 instances
- `modules/rds`: private MySQL RDS
- `envs/dev`: DEV environment
- `envs/prd`: future PRD placeholder

## Prerequisites

- AWS CLI authenticated
- Terraform >= 1.5
- DevOps EC2 security group tagged `Project=hackathon-01`, `Env=devops`, `Student=<project name>`
- Existing EC2 key pair named in `envs/dev/dev.tfvars`
- Remote S3 state bucket and Jenkins credentials

## Required Jenkins credentials (names only)

- `blogflow-db-password`: RDS password

Supply the password securely:

```bash
export TF_VAR_database_password='<provided-by-credential-store>'
```

Do not commit the password.

## Validate

```bash
cd envs/dev
terraform init -backend=false
TF_VAR_database_password='validation-only' terraform validate
terraform fmt -check -recursive
```

## DEV plan

```bash
cd envs/dev
terraform init
terraform plan -var-file=dev.tfvars
```

The Jenkins infrastructure pipeline archives plans, requires approval for apply,
publishes outputs and provides a parameterized approved destroy option.

## Outputs

- `frontend_ip`
- `backend_ip`
- `rds_endpoint`
- `frontend_private_ip`
- `backend_private_ip`

RDS is in private subnets and is not publicly accessible.

## Pause/resume DEV without deleting resources

From the laptop:

```bash
AWS_REGION=ap-southeast-1 ./scripts/pause-dev.sh
AWS_REGION=ap-southeast-1 ./scripts/resume-dev.sh
```

These scripts stop/start project EC2 instances (including the DevOps EC2) and
RDS instances tagged `Project=hackathon-01`. They do **not** run Terraform
destroy and do not delete VPC, subnets, security groups, instances or databases.

RDS must be in a supported state (normally `available` to stop and `stopped` to
start). AWS can restart stopped RDS instances after its managed stop-duration
period, so this is a pause mechanism, not permanent offline storage.

Stopping EC2 instances may release/change automatically assigned public IPs.
Use Elastic IPs or update Jenkins targets/DNS after restart if public addresses
must remain stable.

Do not run `pause-dev.sh` from the DevOps EC2 if you need to run resume locally:
it will stop that EC2 and SSH will disconnect.

## DevOps placement note

If the DevOps EC2 is created in the default VPC by the D1 AWS CLI script while
DEV application resources use a separate Terraform VPC, AWS cannot use the
DevOps security group across VPCs. This configuration uses `devops_public_ip`
as a /32 ingress source for SSH and node_exporter. A same-VPC deployment should
prefer security-group chaining instead.
