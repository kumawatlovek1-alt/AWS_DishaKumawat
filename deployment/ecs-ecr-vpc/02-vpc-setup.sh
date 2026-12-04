#!/usr/bin/env bash
set -euo pipefail

# Task 3 (Part 2): VPC, Public/Private Subnets, IGW, Route Tables, and Security Groups
# Usage: ./02-vpc-setup.sh [--with-nat]
# Note: NAT Gateway incurs ~$0.045/hour + data charges. Omit --with-nat for cost-free subnet setup.

AWS_REGION="${AWS_REGION:-ap-south-1}"
WITH_NAT="${1:-}"
AZ_1="${AWS_REGION}a"
AZ_2="${AWS_REGION}b"

echo "Creating VPC in region ${AWS_REGION}..."
VPC_ID=$(aws ec2 create-vpc --cidr-block 10.0.0.0/16 --region "${AWS_REGION}" \
  --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=AWS_DishaKumawat-VPC}]' \
  --query 'Vpc.VpcId' --output text)

aws ec2 modify-vpc-attribute --vpc-id "${VPC_ID}" --enable-dns-support '{"Value":true}' --region "${AWS_REGION}"
aws ec2 modify-vpc-attribute --vpc-id "${VPC_ID}" --enable-dns-hostnames '{"Value":true}' --region "${AWS_REGION}"

# Internet Gateway
IGW_ID=$(aws ec2 create-internet-gateway --region "${AWS_REGION}" \
  --tag-specifications 'ResourceType=internet-gateway,Tags=[{Key=Name,Value=AWS_DishaKumawat-IGW}]' \
  --query 'InternetGateway.InternetGatewayId' --output text)
aws ec2 attach-internet-gateway --vpc-id "${VPC_ID}" --internet-gateway-id "${IGW_ID}" --region "${AWS_REGION}"

# Subnets: 2 Public + 2 Private
PUB_SUBNET_1=$(aws ec2 create-subnet --vpc-id "${VPC_ID}" --cidr-block 10.0.1.0/24 --availability-zone "${AZ_1}" --region "${AWS_REGION}" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=AWS_DishaKumawat-Public-1}]' --query 'Subnet.SubnetId' --output text)
PUB_SUBNET_2=$(aws ec2 create-subnet --vpc-id "${VPC_ID}" --cidr-block 10.0.2.0/24 --availability-zone "${AZ_2}" --region "${AWS_REGION}" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=AWS_DishaKumawat-Public-2}]' --query 'Subnet.SubnetId' --output text)

PRIV_SUBNET_1=$(aws ec2 create-subnet --vpc-id "${VPC_ID}" --cidr-block 10.0.11.0/24 --availability-zone "${AZ_1}" --region "${AWS_REGION}" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=AWS_DishaKumawat-Private-1}]' --query 'Subnet.SubnetId' --output text)
PRIV_SUBNET_2=$(aws ec2 create-subnet --vpc-id "${VPC_ID}" --cidr-block 10.0.12.0/24 --availability-zone "${AZ_2}" --region "${AWS_REGION}" \
  --tag-specifications 'ResourceType=subnet,Tags=[{Key=Name,Value=AWS_DishaKumawat-Private-2}]' --query 'Subnet.SubnetId' --output text)

aws ec2 modify-subnet-attribute --subnet-id "${PUB_SUBNET_1}" --map-public-ip-on-launch --region "${AWS_REGION}"
aws ec2 modify-subnet-attribute --subnet-id "${PUB_SUBNET_2}" --map-public-ip-on-launch --region "${AWS_REGION}"

# Public Route Table
PUB_RT_ID=$(aws ec2 create-route-table --vpc-id "${VPC_ID}" --region "${AWS_REGION}" \
  --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=AWS_DishaKumawat-Public-RT}]' --query 'RouteTable.RouteTableId' --output text)
aws ec2 create-route --route-table-id "${PUB_RT_ID}" --destination-cidr-block 0.0.0.0/0 --gateway-id "${IGW_ID}" --region "${AWS_REGION}" >/dev/null
aws ec2 associate-route-table --subnet-id "${PUB_SUBNET_1}" --route-table-id "${PUB_RT_ID}" --region "${AWS_REGION}" >/dev/null
aws ec2 associate-route-table --subnet-id "${PUB_SUBNET_2}" --route-table-id "${PUB_RT_ID}" --region "${AWS_REGION}" >/dev/null

# Private Route Table
PRIV_RT_ID=$(aws ec2 create-route-table --vpc-id "${VPC_ID}" --region "${AWS_REGION}" \
  --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=AWS_DishaKumawat-Private-RT}]' --query 'RouteTable.RouteTableId' --output text)
aws ec2 associate-route-table --subnet-id "${PRIV_SUBNET_1}" --route-table-id "${PRIV_RT_ID}" --region "${AWS_REGION}" >/dev/null
aws ec2 associate-route-table --subnet-id "${PRIV_SUBNET_2}" --route-table-id "${PRIV_RT_ID}" --region "${AWS_REGION}" >/dev/null

NAT_GW_ID=""
EIP_ALLOC_ID=""
if [ "${WITH_NAT}" = "--with-nat" ]; then
  echo "Provisioning Elastic IP and NAT Gateway (Paid AWS resource: ~$0.045/hr)..."
  EIP_ALLOC_ID=$(aws ec2 allocate-address --domain vpc --region "${AWS_REGION}" --query 'AllocationId' --output text)
  NAT_GW_ID=$(aws ec2 create-nat-gateway --subnet-id "${PUB_SUBNET_1}" --allocation-id "${EIP_ALLOC_ID}" --region "${AWS_REGION}" \
    --tag-specifications 'ResourceType=natgateway,Tags=[{Key=Name,Value=AWS_DishaKumawat-NAT}]' --query 'NatGateway.NatGatewayId' --output text)
  aws ec2 wait nat-gateway-available --nat-gateway-ids "${NAT_GW_ID}" --region "${AWS_REGION}"
  aws ec2 create-route --route-table-id "${PRIV_RT_ID}" --destination-cidr-block 0.0.0.0/0 --nat-gateway-id "${NAT_GW_ID}" --region "${AWS_REGION}" >/dev/null
fi

# Security Groups: ALB -> ECS Tasks
SG_ALB=$(aws ec2 create-security-group --group-name AWS_DishaKumawat-ALB-SG \
  --description "Allow HTTP 80 from internet to ALB" --vpc-id "${VPC_ID}" --region "${AWS_REGION}" --query 'GroupId' --output text)
aws ec2 authorize-security-group-ingress --group-id "${SG_ALB}" --protocol tcp --port 80 --cidr 0.0.0.0/0 --region "${AWS_REGION}"

SG_ECS=$(aws ec2 create-security-group --group-name AWS_DishaKumawat-ECS-Tasks-SG \
  --description "Allow ports 3000 and 5000 only from ALB" --vpc-id "${VPC_ID}" --region "${AWS_REGION}" --query 'GroupId' --output text)
aws ec2 authorize-security-group-ingress --group-id "${SG_ECS}" --protocol tcp --port 3000 --source-group "${SG_ALB}" --region "${AWS_REGION}"
aws ec2 authorize-security-group-ingress --group-id "${SG_ECS}" --protocol tcp --port 5000 --source-group "${SG_ALB}" --region "${AWS_REGION}"

cat << EOF > deployment/ecs-ecr-vpc/vpc-outputs.env
AWS_REGION=${AWS_REGION}
VPC_ID=${VPC_ID}
IGW_ID=${IGW_ID}
PUB_SUBNET_1=${PUB_SUBNET_1}
PUB_SUBNET_2=${PUB_SUBNET_2}
PRIV_SUBNET_1=${PRIV_SUBNET_1}
PRIV_SUBNET_2=${PRIV_SUBNET_2}
PUB_RT_ID=${PUB_RT_ID}
PRIV_RT_ID=${PRIV_RT_ID}
NAT_GW_ID=${NAT_GW_ID}
EIP_ALLOC_ID=${EIP_ALLOC_ID}
SG_ALB=${SG_ALB}
SG_ECS=${SG_ECS}
EOF

echo "VPC resources saved to deployment/ecs-ecr-vpc/vpc-outputs.env"
cat deployment/ecs-ecr-vpc/vpc-outputs.env
