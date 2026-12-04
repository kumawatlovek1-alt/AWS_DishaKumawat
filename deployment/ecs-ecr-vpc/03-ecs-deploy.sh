#!/usr/bin/env bash
set -euo pipefail

# Task 3 (Part 3): Provision ALB, Target Groups, ECS Cluster, Task Definitions, and ECS Services
# Prerequisite: Run 01-ecr-push.sh and 02-vpc-setup.sh first.

source deployment/ecs-ecr-vpc/vpc-outputs.env

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
CLUSTER_NAME="aws-dishakumawat-cluster"
EXEC_ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/ecsTaskExecutionRole"

# Ensure ecsTaskExecutionRole exists
if ! aws iam get-role --role-name ecsTaskExecutionRole >/dev/null 2>&1; then
  aws iam create-role --role-name ecsTaskExecutionRole \
    --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ecs-tasks.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
  aws iam attach-role-policy --role-name ecsTaskExecutionRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy
fi

# CloudWatch Log Groups
aws logs create-log-group --log-group-name /ecs/aws-dishakumawat-backend --region "${AWS_REGION}" 2>/dev/null || true
aws logs create-log-group --log-group-name /ecs/aws-dishakumawat-frontend --region "${AWS_REGION}" 2>/dev/null || true

# Application Load Balancer in Public Subnets
ALB_ARN=$(aws elbv2 create-load-balancer \
  --name aws-dishakumawat-alb \
  --subnets "${PUB_SUBNET_1}" "${PUB_SUBNET_2}" \
  --security-groups "${SG_ALB}" \
  --scheme internet-facing \
  --type application \
  --region "${AWS_REGION}" \
  --query 'LoadBalancers[0].LoadBalancerArn' --output text)

ALB_DNS=$(aws elbv2 describe-load-balancers --load-balancer-arns "${ALB_ARN}" --region "${AWS_REGION}" \
  --query 'LoadBalancers[0].DNSName' --output text)

# Target Groups
TG_FRONTEND_ARN=$(aws elbv2 create-target-group \
  --name tg-dishakumawat-frontend \
  --protocol HTTP --port 3000 \
  --vpc-id "${VPC_ID}" \
  --target-type ip \
  --health-check-path /health \
  --health-check-interval-seconds 30 \
  --region "${AWS_REGION}" \
  --query 'TargetGroups[0].TargetGroupArn' --output text)

TG_BACKEND_ARN=$(aws elbv2 create-target-group \
  --name tg-dishakumawat-backend \
  --protocol HTTP --port 5000 \
  --vpc-id "${VPC_ID}" \
  --target-type ip \
  --health-check-path /api/health \
  --health-check-interval-seconds 30 \
  --region "${AWS_REGION}" \
  --query 'TargetGroups[0].TargetGroupArn' --output text)

# Listener on Port 80 -> default to Frontend
LISTENER_ARN=$(aws elbv2 create-listener \
  --load-balancer-arn "${ALB_ARN}" \
  --protocol HTTP --port 80 \
  --default-actions Type=forward,TargetGroupArn="${TG_FRONTEND_ARN}" \
  --region "${AWS_REGION}" \
  --query 'Listeners[0].ListenerArn' --output text)

# Listener rule forwarding Flask API paths to Backend Target Group
aws elbv2 create-rule \
  --listener-arn "${LISTENER_ARN}" \
  --priority 10 \
  --conditions Field=path-pattern,Values='/api/health','/api/message','/api/submit','/api/submissions' \
  --actions Type=forward,TargetGroupArn="${TG_BACKEND_ARN}" \
  --region "${AWS_REGION}" >/dev/null

# Render Task Definitions with account ID, region, and ALB DNS
sed -e "s|__ACCOUNT_ID__|${ACCOUNT_ID}|g" \
    -e "s|__AWS_REGION__|${AWS_REGION}|g" \
    -e "s|__EXEC_ROLE_ARN__|${EXEC_ROLE_ARN}|g" \
    deployment/ecs-ecr-vpc/backend-task-definition.json > /tmp/backend-td.json

sed -e "s|__ACCOUNT_ID__|${ACCOUNT_ID}|g" \
    -e "s|__AWS_REGION__|${AWS_REGION}|g" \
    -e "s|__EXEC_ROLE_ARN__|${EXEC_ROLE_ARN}|g" \
    -e "s|__BACKEND_URL__|http://${ALB_DNS}|g" \
    deployment/ecs-ecr-vpc/frontend-task-definition.json > /tmp/frontend-td.json

aws ecs register-task-definition --cli-input-json file:///tmp/backend-td.json --region "${AWS_REGION}" >/dev/null
aws ecs register-task-definition --cli-input-json file:///tmp/frontend-td.json --region "${AWS_REGION}" >/dev/null

# Create ECS Cluster
aws ecs create-cluster --cluster-name "${CLUSTER_NAME}" --region "${AWS_REGION}" >/dev/null

# Choose subnets based on whether NAT Gateway was provisioned
if [ -n "${NAT_GW_ID:-}" ]; then
  TASK_SUBNETS="[${PRIV_SUBNET_1},${PRIV_SUBNET_2}]"
  ASSIGN_PUB_IP="DISABLED"
else
  TASK_SUBNETS="[${PUB_SUBNET_1},${PUB_SUBNET_2}]"
  ASSIGN_PUB_IP="ENABLED"
fi

# Create Backend ECS Service
aws ecs create-service \
  --cluster "${CLUSTER_NAME}" \
  --service-name aws-dishakumawat-backend-svc \
  --task-definition aws-dishakumawat-backend \
  --desired-count 1 \
  --launch-type FARGATE \
  --network-configuration "awsvpcConfiguration={subnets=${TASK_SUBNETS},securityGroups=[${SG_ECS}],assignPublicIp=${ASSIGN_PUB_IP}}" \
  --load-balancers "targetGroupArn=${TG_BACKEND_ARN},containerName=backend,containerPort=5000" \
  --region "${AWS_REGION}" >/dev/null

# Create Frontend ECS Service
aws ecs create-service \
  --cluster "${CLUSTER_NAME}" \
  --service-name aws-dishakumawat-frontend-svc \
  --task-definition aws-dishakumawat-frontend \
  --desired-count 1 \
  --launch-type FARGATE \
  --network-configuration "awsvpcConfiguration={subnets=${TASK_SUBNETS},securityGroups=[${SG_ECS}],assignPublicIp=${ASSIGN_PUB_IP}}" \
  --load-balancers "targetGroupArn=${TG_FRONTEND_ARN},containerName=frontend,containerPort=3000" \
  --region "${AWS_REGION}" >/dev/null

cat << EOF >> deployment/ecs-ecr-vpc/vpc-outputs.env
CLUSTER_NAME=${CLUSTER_NAME}
ALB_ARN=${ALB_ARN}
ALB_DNS=${ALB_DNS}
TG_FRONTEND_ARN=${TG_FRONTEND_ARN}
TG_BACKEND_ARN=${TG_BACKEND_ARN}
EOF

echo "=================================================="
echo "ECS Deployment initiated!"
echo "Wait 1-2 minutes for Fargate tasks to pass ALB health checks."
echo "Application URL: http://${ALB_DNS}"
echo "Health check URL: http://${ALB_DNS}/api/health"
echo "=================================================="
