#!/usr/bin/env bash
set -Eeuo pipefail

AWS_REGION="${AWS_REGION:-ap-southeast-1}"
PROJECT_TAG="${PROJECT_TAG:-hackathon-01}"
export AWS_PAGER=""

require_command() {
    command -v "$1" >/dev/null 2>&1 || {
        echo "Required command not found: $1" >&2
        exit 1
    }
}

require_command aws

mapfile -t INSTANCE_IDS < <(
    aws ec2 describe-instances \
        --region "$AWS_REGION" \
        --filters \
        "Name=tag:Project,Values=${PROJECT_TAG}" \
        "Name=instance-state-name,Values=pending,running" \
        --query 'Reservations[].Instances[].InstanceId' \
        --output text |
        xargs -n1 2>/dev/null || true
)

if (( ${#INSTANCE_IDS[@]} > 0 )) && [[ -n "${INSTANCE_IDS[0]}" ]]; then
    echo "Stopping EC2 instances:"
    printf '  %s\n' "${INSTANCE_IDS[@]}"
    aws ec2 stop-instances --region "$AWS_REGION" --instance-ids "${INSTANCE_IDS[@]}" >/dev/null
    aws ec2 wait instance-stopped --region "$AWS_REGION" --instance-ids "${INSTANCE_IDS[@]}"
else
    echo "No running/pending Project=${PROJECT_TAG} EC2 instances found."
fi

RDS_INSTANCES=()
while read -r DB_ID; do
    [[ -n "$DB_ID" ]] || continue
    ARN=$(aws rds describe-db-instances \
        --region "$AWS_REGION" \
        --db-instance-identifier "$DB_ID" \
        --query 'DBInstances[0].DBInstanceArn' \
        --output text)

    TAG_PROJECT=$(aws rds list-tags-for-resource \
        --region "$AWS_REGION" \
        --resource-name "$ARN" \
        --query "TagList[?Key=='Project'].Value | [0]" \
        --output text)

    if [[ "$TAG_PROJECT" == "$PROJECT_TAG" ]]; then
        RDS_INSTANCES+=("$DB_ID")
    fi
done < <(
    aws rds describe-db-instances \
        --region "$AWS_REGION" \
        --query 'DBInstances[].DBInstanceIdentifier' \
        --output text |
        xargs -n1 2>/dev/null || true
)

if (( ${#RDS_INSTANCES[@]} > 0)); then
    echo "Stopping RDS instances:"
    for DB_ID in "${RDS_INSTANCES[@]}"; do
        STATUS=$(aws rds describe-db-instances \
            --region "$AWS_REGION" \
            --db-instance-identifier "$DB_ID" \
            --query 'DBInstances[0].DBInstanceStatus' \
            --output text)
        echo "  $DB_ID ($STATUS)"
        if [[ "$STATUS" == "available" ]]; then
            aws rds stop-db-instance --region "$AWS_REGION" \
                --db-instance-identifier "$DB_ID" >/dev/null
        fi
    done
else
    echo "No Project=${PROJECT_TAG} RDS instances found."
fi

echo
echo "Pause request submitted."
echo "EC2 instances and available RDS instances should stop; resources were not deleted."
echo "AWS may take several minutes to complete. RDS can be automatically restarted by AWS after a maximum configured stop period."
