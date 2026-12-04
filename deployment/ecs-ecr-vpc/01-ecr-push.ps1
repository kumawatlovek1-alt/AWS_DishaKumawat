# Task 3 (Part 1): Build & Push Docker Images to Amazon ECR (Windows PowerShell)
# Prerequisites: AWS CLI v2 configured (`aws configure`), Docker Desktop running.

$ErrorActionPreference = "Stop"

$AWS_REGION = if ($env:AWS_REGION) { $env:AWS_REGION } else { "ap-south-1" }
$ACCOUNT_ID = (aws sts get-caller-identity --query Account --output text).Trim()
$ECR_REGISTRY = "$ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"
$BACKEND_REPO = "aws-dishakumawat-backend"
$FRONTEND_REPO = "aws-dishakumawat-frontend"

Write-Host "Using AWS Account: $ACCOUNT_ID | Region: $AWS_REGION" -ForegroundColor Cyan

# 1. Create ECR Repositories (ignore if already created)
aws ecr describe-repositories --repository-names $BACKEND_REPO --region $AWS_REGION 2>$null
if ($LASTEXITCODE -ne 0) {
    aws ecr create-repository --repository-name $BACKEND_REPO --region $AWS_REGION --image-scanning-configuration scanOnPush=true
}

aws ecr describe-repositories --repository-names $FRONTEND_REPO --region $AWS_REGION 2>$null
if ($LASTEXITCODE -ne 0) {
    aws ecr create-repository --repository-name $FRONTEND_REPO --region $AWS_REGION --image-scanning-configuration scanOnPush=true
}

# 2. Authenticate Docker to ECR
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $ECR_REGISTRY

# 3. Build, Tag, and Push Backend Image
docker build -t "${BACKEND_REPO}:latest" ./backend
docker tag "${BACKEND_REPO}:latest" "${ECR_REGISTRY}/${BACKEND_REPO}:latest"
docker push "${ECR_REGISTRY}/${BACKEND_REPO}:latest"

# 4. Build, Tag, and Push Frontend Image
docker build -t "${FRONTEND_REPO}:latest" ./frontend
docker tag "${FRONTEND_REPO}:latest" "${ECR_REGISTRY}/${FRONTEND_REPO}:latest"
docker push "${ECR_REGISTRY}/${FRONTEND_REPO}:latest"

Write-Host "ECR push completed successfully!" -ForegroundColor Green
Write-Host "Backend Image:  ${ECR_REGISTRY}/${BACKEND_REPO}:latest"
Write-Host "Frontend Image: ${ECR_REGISTRY}/${FRONTEND_REPO}:latest"
