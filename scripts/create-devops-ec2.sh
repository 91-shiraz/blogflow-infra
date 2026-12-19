
#!/usr/bin/env bash

set -Eeuo pipefail

# ============================================================
# BlogFlow - DevOps EC2 Provisioning
# Created using AWS CLI only (Assignment Phase 1)
# ============================================================

# Configuration
AWS_REGION="${AWS_REGION:-ap-southeast-1}"
PROJECT_TAG="${PROJECT_TAG:-hackathon-01}"
STUDENT_TAG="${STUDENT_TAG:-shiraz}"
ENV_TAG="devops"
MANAGED_BY="aws-cli"

INSTANCE_NAME="${STUDENT_TAG}-devops-ec2"
KEY_NAME="${STUDENT_TAG}-devops-key"
SG_NAME="${STUDENT_TAG}-devops-sg"
ROLE_NAME="${STUDENT_TAG}-devops-role"
INSTANCE_PROFILE_NAME="${STUDENT_TAG}-devops-profile"

INSTANCE_TYPE="t3.medium"
ROOT_VOLUME_SIZE=20

KEY_FILE="${HOME}/.ssh/${KEY_NAME}.pem"

# ============================================================
# Helper functions
# ============================================================

log() {
    echo
    echo "[INFO] $1"
}

fail() {
    echo "[ERROR] $1" >&2
    exit 1
}

aws_cli() {
    aws --region "$AWS_REGION" "$@"
}

require_command() {
    command -v "$1" >/dev/null 2>&1 ||
        fail "$1 is required but not installed."
}

# ============================================================
# Prerequisites
# ============================================================

require_command aws
require_command curl

export AWS_PAGER=""

log "Checking AWS CLI authentication..."

aws_cli sts get-caller-identity >/dev/null ||
    fail "AWS authentication failed. Run aws configure or configure an AWS profile."

ACCOUNT_ID=$(aws_cli sts get-caller-identity \
    --query Account --output text)

log "AWS Account: ${ACCOUNT_ID}"
log "AWS Region: ${AWS_REGION}"

# ============================================================
# Detect public IP
# ============================================================

MY_IP_CIDR="${MY_IP_CIDR:-$(curl -fsS https://checkip.amazonaws.com | tr -d '[:space:]')/32}"

[[ "$MY_IP_CIDR" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}/32$ ]] ||
    fail "MY_IP_CIDR must be a valid IPv4 /32 CIDR."

log "Your public IP: ${MY_IP_CIDR}"

# ============================================================
# Common resource tags
# ============================================================

# ============================================================
# Default VPC and subnet
# ============================================================

log "Finding default VPC..."

VPC_ID=$(aws_cli ec2 describe-vpcs \
    --filters Name=isDefault,Values=true \
    --query 'Vpcs[0].VpcId' \
    --output text)

[[ "$VPC_ID" != "None" && -n "$VPC_ID" ]] ||
    fail "No default VPC found in ${AWS_REGION}."

SUBNET_ID=$(aws_cli ec2 describe-subnets \
    --filters \
        "Name=vpc-id,Values=${VPC_ID}" \
        Name=default-for-az,Values=true \
    --query 'Subnets[0].SubnetId' \
    --output text)

[[ "$SUBNET_ID" != "None" && -n "$SUBNET_ID" ]] ||
    fail "No default subnet found in the default VPC."

log "VPC: ${VPC_ID}"
log "Subnet: ${SUBNET_ID}"

# ============================================================
# Create SSH Key Pair
# ============================================================

log "Checking SSH key pair..."

mkdir -p "${HOME}/.ssh"
chmod 700 "${HOME}/.ssh"

if aws_cli ec2 describe-key-pairs \
    --key-names "$KEY_NAME" >/dev/null 2>&1; then

    [[ -f "$KEY_FILE" ]] ||
        fail "AWS key pair exists, but local private key is missing: ${KEY_FILE}"

    log "Existing key pair will be reused."

else

    log "Creating new EC2 key pair..."

    umask 077

    aws_cli ec2 create-key-pair \
        --key-name "$KEY_NAME" \
        --key-type rsa \
        --key-format pem \
        --tag-specifications \
        "ResourceType=key-pair,Tags=[{Key=Name,Value=${KEY_NAME}},{Key=Project,Value=${PROJECT_TAG}},{Key=Student,Value=${STUDENT_TAG}},{Key=Owner,Value=${STUDENT_TAG}},{Key=Env,Value=${ENV_TAG}},{Key=ManagedBy,Value=${MANAGED_BY}}]" \
        --query KeyMaterial \
        --output text > "$KEY_FILE"

    chmod 400 "$KEY_FILE"

    log "Private key saved to ${KEY_FILE}"
fi

# ============================================================
# Create Security Group
# ============================================================

log "Checking Security Group..."

SG_ID=$(aws_cli ec2 describe-security-groups \
    --filters \
        "Name=group-name,Values=${SG_NAME}" \
        "Name=vpc-id,Values=${VPC_ID}" \
    --query 'SecurityGroups[0].GroupId' \
    --output text)

if [[ "$SG_ID" == "None" || -z "$SG_ID" ]]; then

    log "Creating Security Group..."

    SG_ID=$(aws_cli ec2 create-security-group \
        --group-name "$SG_NAME" \
        --description "BlogFlow DevOps EC2 security group" \
        --vpc-id "$VPC_ID" \
        --tag-specifications \
        "ResourceType=security-group,Tags=[{Key=Name,Value=${SG_NAME}},{Key=Project,Value=${PROJECT_TAG}},{Key=Student,Value=${STUDENT_TAG}},{Key=Owner,Value=${STUDENT_TAG}},{Key=Env,Value=${ENV_TAG}},{Key=ManagedBy,Value=${MANAGED_BY}}]" \
        --query GroupId \
        --output text)

fi

log "Security Group: ${SG_ID}"

# ============================================================
# Configure ingress rules
# SSH, Jenkins, Grafana and Prometheus from your IP only
# ============================================================

for PORT in 22 8080 3000 9090; do
    EXISTING_CIDRS=$(aws_cli ec2 describe-security-groups \
        --group-ids "$SG_ID" \
        --query "SecurityGroups[0].IpPermissions[?FromPort==\`${PORT}\` && ToPort==\`${PORT}\`].IpRanges[].CidrIp" \
        --output text)

    if [[ " $EXISTING_CIDRS " != *" ${MY_IP_CIDR} "* ]]; then

        log "Adding ingress rule: TCP ${PORT}"

        aws_cli ec2 authorize-security-group-ingress \
            --group-id "$SG_ID" \
            --ip-permissions \
            "IpProtocol=tcp,FromPort=${PORT},ToPort=${PORT},IpRanges=[{CidrIp=${MY_IP_CIDR},Description=Admin-access}]"

    else
        log "Ingress rule TCP ${PORT} already exists."
    fi

done

# ============================================================
# Create IAM Role
# ============================================================

log "Checking IAM Role..."

if ! aws iam get-role \
    --role-name "$ROLE_NAME" >/dev/null 2>&1; then

    log "Creating IAM trust policy..."

    TRUST_POLICY_FILE=$(mktemp)

    cat > "$TRUST_POLICY_FILE" <<'POLICY'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "ec2.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
POLICY

    aws iam create-role \
        --role-name "$ROLE_NAME" \
        --assume-role-policy-document "file://${TRUST_POLICY_FILE}" \
        --description "BlogFlow DevOps EC2 IAM role" \
        --tags \
            Key=Project,Value="${PROJECT_TAG}" \
            Key=Student,Value="${STUDENT_TAG}" \
            Key=Owner,Value="${STUDENT_TAG}" \
            Key=Env,Value="${ENV_TAG}" \
            Key=ManagedBy,Value="${MANAGED_BY}" \
        >/dev/null

    rm -f "$TRUST_POLICY_FILE"

else
    log "Existing IAM Role will be reused."
fi

# ============================================================
# Attach scoped Terraform IAM permissions
# ============================================================

log "Configuring scoped Terraform IAM permissions..."

POLICY_NAME="BlogFlowTerraformPolicy"

POLICY_FILE=$(mktemp)

cat > "$POLICY_FILE" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "TerraformEC2AndNetworking",
      "Effect": "Allow",
      "Action": [
        "ec2:Describe*",
        "ec2:CreateVpc",
        "ec2:DeleteVpc",
        "ec2:ModifyVpcAttribute",
        "ec2:CreateSubnet",
        "ec2:DeleteSubnet",
        "ec2:ModifySubnetAttribute",
        "ec2:CreateInternetGateway",
        "ec2:AttachInternetGateway",
        "ec2:DetachInternetGateway",
        "ec2:DeleteInternetGateway",
        "ec2:CreateRouteTable",
        "ec2:DeleteRouteTable",
        "ec2:CreateRoute",
        "ec2:DeleteRoute",
        "ec2:AssociateRouteTable",
        "ec2:DisassociateRouteTable",
        "ec2:CreateSecurityGroup",
        "ec2:DeleteSecurityGroup",
        "ec2:AuthorizeSecurityGroupIngress",
        "ec2:AuthorizeSecurityGroupEgress",
        "ec2:RevokeSecurityGroupIngress",
        "ec2:RevokeSecurityGroupEgress",
        "ec2:RunInstances",
        "ec2:TerminateInstances",
        "ec2:CreateTags",
        "ec2:DeleteTags",
        "ec2:AllocateAddress",
        "ec2:ReleaseAddress",
        "ec2:AssociateAddress",
        "ec2:DisassociateAddress"
      ],
      "Resource": "*"
    },
    {
      "Sid": "TerraformRDS",
      "Effect": "Allow",
      "Action": [
        "rds:Describe*",
        "rds:CreateDBInstance",
        "rds:DeleteDBInstance",
        "rds:ModifyDBInstance",
        "rds:AddTagsToResource",
        "rds:RemoveTagsFromResource",
        "rds:CreateDBSubnetGroup",
        "rds:DeleteDBSubnetGroup",
        "rds:ModifyDBSubnetGroup"
      ],
      "Resource": "*"
    },
    {
      "Sid": "TerraformS3State",
      "Effect": "Allow",
      "Action": [
        "s3:ListBucket",
        "s3:GetBucketLocation"
      ],
      "Resource": "arn:aws:s3:::blogflow-terraform-state-shiraz-2026"
    },
    {
      "Sid": "TerraformS3StateObjects",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject"
      ],
      "Resource": "arn:aws:s3:::blogflow-terraform-state-shiraz-2026/*"
    },
    {
      "Sid": "UbuntuAMIParameter",
      "Effect": "Allow",
      "Action": [
        "ssm:GetParameter"
      ],
      "Resource": "*"
    }
  ]
}
EOF

aws iam put-role-policy \
    --role-name "$ROLE_NAME" \
    --policy-name "$POLICY_NAME" \
    --policy-document "file://${POLICY_FILE}"

rm -f "$POLICY_FILE"

# Remove broad PowerUserAccess if previously attached.
POWER_USER_ARN="arn:aws:iam::aws:policy/PowerUserAccess"

ATTACHED=$(aws iam list-attached-role-policies \
    --role-name "$ROLE_NAME" \
    --query "AttachedPolicies[?PolicyArn=='${POWER_USER_ARN}'].PolicyArn | [0]" \
    --output text)

if [[ "$ATTACHED" != "None" && -n "$ATTACHED" ]]; then
    aws iam detach-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-arn "$POWER_USER_ARN"
fi

# ============================================================
# Create Instance Profile
# ============================================================

log "Checking IAM Instance Profile..."

if ! aws iam get-instance-profile \
    --instance-profile-name "$INSTANCE_PROFILE_NAME" \
    >/dev/null 2>&1; then

    aws iam create-instance-profile \
        --instance-profile-name "$INSTANCE_PROFILE_NAME" \
        --tags \
            Key=Project,Value="${PROJECT_TAG}" \
            Key=Student,Value="${STUDENT_TAG}" \
            Key=Owner,Value="${STUDENT_TAG}" \
            Key=Env,Value="${ENV_TAG}" \
            Key=ManagedBy,Value="${MANAGED_BY}" \
        >/dev/null

fi

PROFILE_ROLE=$(aws iam get-instance-profile \
    --instance-profile-name "$INSTANCE_PROFILE_NAME" \
    --query "InstanceProfile.Roles[?RoleName=='${ROLE_NAME}'].RoleName | [0]" \
    --output text)

if [[ "$PROFILE_ROLE" == "None" || -z "$PROFILE_ROLE" ]]; then

    log "Adding IAM Role to Instance Profile..."

    aws iam add-role-to-instance-profile \
        --instance-profile-name "$INSTANCE_PROFILE_NAME" \
        --role-name "$ROLE_NAME"

fi

log "Waiting for IAM propagation..."
sleep 15

# ============================================================
# Get Ubuntu 22.04 AMI from AWS SSM Parameter Store
# ============================================================

log "Finding latest Ubuntu 22.04 AMI..."

AMI_ID=$(aws_cli ssm get-parameter \
    --name "/aws/service/canonical/ubuntu/server/22.04/stable/current/amd64/hvm/ebs-gp2/ami-id" \
    --query 'Parameter.Value' \
    --output text)

log "Ubuntu AMI: ${AMI_ID}"

# ============================================================
# Create or reuse DevOps EC2
# ============================================================

log "Checking existing DevOps EC2..."

EXISTING_INSTANCE=$(aws_cli ec2 describe-instances \
    --filters \
        "Name=tag:Name,Values=${INSTANCE_NAME}" \
        Name=instance-state-name,Values=pending,running,stopped \
    --query 'Reservations[].Instances[].[InstanceId,State.Name]' \
    --output text | head -n 1)

if [[ -n "$EXISTING_INSTANCE" ]]; then

    read -r INSTANCE_ID INSTANCE_STATE <<< "$EXISTING_INSTANCE"

    log "Existing instance found: ${INSTANCE_ID}"

    if [[ "$INSTANCE_STATE" == "stopped" ]]; then
        aws_cli ec2 start-instances \
            --instance-ids "$INSTANCE_ID" >/dev/null
    fi

else

    log "Launching new DevOps EC2..."

    INSTANCE_ID=$(aws_cli ec2 run-instances \
        --image-id "$AMI_ID" \
        --instance-type "$INSTANCE_TYPE" \
        --key-name "$KEY_NAME" \
        --iam-instance-profile "Name=${INSTANCE_PROFILE_NAME}" \
        --network-interfaces \
        "AssociatePublicIpAddress=true,DeviceIndex=0,SubnetId=${SUBNET_ID},Groups=[${SG_ID}]" \
        --block-device-mappings \
        "DeviceName=/dev/sda1,Ebs={VolumeSize=${ROOT_VOLUME_SIZE},VolumeType=gp3,Encrypted=true,DeleteOnTermination=true}" \
        --tag-specifications \
        "ResourceType=instance,Tags=[{Key=Name,Value=${INSTANCE_NAME}},{Key=Project,Value=${PROJECT_TAG}},{Key=Student,Value=${STUDENT_TAG}},{Key=Owner,Value=${STUDENT_TAG}},{Key=Env,Value=${ENV_TAG}},{Key=ManagedBy,Value=${MANAGED_BY}}]" \
        "ResourceType=volume,Tags=[{Key=Project,Value=${PROJECT_TAG}},{Key=Student,Value=${STUDENT_TAG}},{Key=Owner,Value=${STUDENT_TAG}},{Key=Env,Value=${ENV_TAG}},{Key=ManagedBy,Value=${MANAGED_BY}}]" \
        --query 'Instances[0].InstanceId' \
        --output text)

fi

# ============================================================
# Wait for EC2 and display connection details
# ============================================================

log "Waiting for EC2 instance to become available..."

aws_cli ec2 wait instance-running \
    --instance-ids "$INSTANCE_ID"

PUBLIC_IP=$(aws_cli ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

log "DevOps EC2 Successfully Provisioned!"

echo
echo "=================================================="
echo "              BLOGFLOW DEVOPS EC2"
echo "=================================================="
echo "AWS Region:       ${AWS_REGION}"
echo "Instance ID:      ${INSTANCE_ID}"
echo "Public IP:        ${PUBLIC_IP}"
echo "Instance Type:    ${INSTANCE_TYPE}"
echo "AMI:              Ubuntu 22.04"
echo "Root Volume:      ${ROOT_VOLUME_SIZE} GB gp3"
echo "Security Group:   ${SG_ID}"
echo "IAM Role:         ${ROLE_NAME}"
echo "Key File:         ${KEY_FILE}"
echo "=================================================="
echo
echo "SSH Command:"
echo "ssh -i ${KEY_FILE} ubuntu@${PUBLIC_IP}"
echo
echo "Jenkins:    http://${PUBLIC_IP}:8080"
echo "Grafana:    http://${PUBLIC_IP}:3000"
echo "Prometheus: http://${PUBLIC_IP}:9090"
echo
