#!/usr/bin/env bash
set -euo pipefail

# Task 3 (Part 1): Build & Push Docker Images to Amazon ECR (Bash / Git Bash)
AWS_REGION="${AWS_REGION:-ap-south-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
BACKEND_REPO="aws-dishakumawat-backend"
FRONTEND_REPO="aws-dishakumawat-frontend"

echo "Using AWS Account: ${ACCOUNT_ID} | Region: ${AWS_REGION}"

aws ecr describe-repositories --repository-names "${BACKEND_REPO}" --region "${AWS_REGION}" >/dev/null 2>&1 || \
  aws ecr create-repository --repository-name "${BACKEND_REPO}" --region "${AWS_REGION}" --image-scanning-configuration scanOnPush=true

aws ecr describe-repositories --repository-names "${FRONTEND_REPO}" --region "${AWS_REGION}" >/dev/null 2>&1 || \
  aws ecr create-repository --repository-name "${FRONTEND_REPO}" --region "${AWS_REGION}" --image-scanning-configuration scanOnPush=true

aws ecr get-login-password --region "${AWS_REGION}" | \
  docker login --username AWS --password-stdin "${ECR_REGISTRY}"

docker build -t "${BACKEND_REPO}:latest" ./backend
docker tag "${BACKEND_REPO}:latest" "${ECR_REGISTRY}/${BACKEND_REPO}:latest"
docker push "${ECR_REGISTRY}/${BACKEND_REPO}:latest"

docker build -t "${FRONTEND_REPO}:latest" ./frontend
docker tag "${FRONTEND_REPO}:latest" "${ECR_REGISTRY}/${FRONTEND_REPO}:latest"
docker push "${ECR_REGISTRY}/${FRONTEND_REPO}:latest"

echo "Pushed:"
echo "  ${ECR_REGISTRY}/${BACKEND_REPO}:latest"
echo "  ${ECR_REGISTRY}/${FRONTEND_REPO}:latest"
