#!/usr/bin/env bash
set -euo pipefail

# Task 3 (Part 4): Full Cleanup Script to Avoid Unexpected AWS Billing
source deployment/ecs-ecr-vpc/vpc-outputs.env

echo "Scaling down and deleting ECS services..."
aws ecs update-service --cluster "${CLUSTER_NAME}" --service aws-dishakumawat-frontend-svc --desired-count 0 --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ecs update-service --cluster "${CLUSTER_NAME}" --service aws-dishakumawat-backend-svc --desired-count 0 --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ecs delete-service --cluster "${CLUSTER_NAME}" --service aws-dishakumawat-frontend-svc --force --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ecs delete-service --cluster "${CLUSTER_NAME}" --service aws-dishakumawat-backend-svc --force --region "${AWS_REGION}" >/dev/null 2>&1 || true

echo "Waiting 20s for ENIs to detach before deleting ALB/Target Groups..."
sleep 20

aws elbv2 delete-load-balancer --load-balancer-arn "${ALB_ARN}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
sleep 15
aws elbv2 delete-target-group --target-group-arn "${TG_FRONTEND_ARN}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws elbv2 delete-target-group --target-group-arn "${TG_BACKEND_ARN}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ecs delete-cluster --cluster "${CLUSTER_NAME}" --region "${AWS_REGION}" >/dev/null 2>&1 || true

if [ -n "${NAT_GW_ID:-}" ]; then
  echo "Deleting NAT Gateway and releasing Elastic IP..."
  aws ec2 delete-nat-gateway --nat-gateway-id "${NAT_GW_ID}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
  sleep 30
  aws ec2 release-address --allocation-id "${EIP_ALLOC_ID}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
fi

echo "Deleting ECR repositories..."
aws ecr delete-repository --repository-name aws-dishakumawat-backend --force --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ecr delete-repository --repository-name aws-dishakumawat-frontend --force --region "${AWS_REGION}" >/dev/null 2>&1 || true

echo "Deleting Security Groups, Subnets, Route Tables, IGW, and VPC..."
aws ec2 delete-security-group --group-id "${SG_ECS}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ec2 delete-security-group --group-id "${SG_ALB}" --region "${AWS_REGION}" >/dev/null 2>&1 || true

aws ec2 delete-subnet --subnet-id "${PUB_SUBNET_1}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ec2 delete-subnet --subnet-id "${PUB_SUBNET_2}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ec2 delete-subnet --subnet-id "${PRIV_SUBNET_1}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ec2 delete-subnet --subnet-id "${PRIV_SUBNET_2}" --region "${AWS_REGION}" >/dev/null 2>&1 || true

aws ec2 delete-route-table --route-table-id "${PUB_RT_ID}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ec2 delete-route-table --route-table-id "${PRIV_RT_ID}" --region "${AWS_REGION}" >/dev/null 2>&1 || true

aws ec2 detach-internet-gateway --internet-gateway-id "${IGW_ID}" --vpc-id "${VPC_ID}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ec2 delete-internet-gateway --internet-gateway-id "${IGW_ID}" --region "${AWS_REGION}" >/dev/null 2>&1 || true
aws ec2 delete-vpc --vpc-id "${VPC_ID}" --region "${AWS_REGION}" >/dev/null 2>&1 || true

echo "Cleanup complete! Double-check AWS Billing & EC2/ECS/VPC consoles to confirm zero active resources."
