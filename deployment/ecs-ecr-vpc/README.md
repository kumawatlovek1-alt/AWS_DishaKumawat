# Task 3: Docker + Amazon ECR + Amazon ECS (Fargate) + VPC Guide

## Architecture Summary
1. **Docker & Docker Compose:** Local multi-container verification (`docker/docker-compose.yml`).
2. **Amazon ECR:** Two private repositories (`aws-dishakumawat-backend`, `aws-dishakumawat-frontend`).
3. **Amazon VPC (`10.0.0.0/16`):**
   - 2 Public Subnets (`10.0.1.0/24`, `10.0.2.0/24`) + Internet Gateway + Public Route Table
   - 2 Private Subnets (`10.0.11.0/24`, `10.0.12.0/24`) + Private Route Table
4. **Application Load Balancer (ALB):**
   - Public HTTP Port `80`
   - Listener Rule `/api/health`, `/api/message`, `/api/submit`, `/api/submissions` -> Backend Target Group (Port `5000`)
   - Default Rule `/*` -> Frontend Target Group (Port `3000`)
5. **Amazon ECS (Fargate):**
   - Cluster `aws-dishakumawat-cluster`
   - `aws-dishakumawat-backend-svc` (0.25 vCPU, 512 MB)
   - `aws-dishakumawat-frontend-svc` (0.25 vCPU, 512 MB, `BACKEND_URL=http://<ALB_DNS>`)

## Important Cost Note: NAT Gateway vs Public Subnets with Strict Security Groups
- **NAT Gateway Cost:** An AWS NAT Gateway costs **~$0.045/hour (~$32.40/month)** plus **$0.045/GB** processed, plus Elastic IP charges. It is **NOT included in the AWS Free Tier**.
- **Default Assignment Mode (No NAT Gateway):** By default, `02-vpc-setup.sh` creates both Public and Private subnets so your VPC topology is complete, and `03-ecs-deploy.sh` places the Fargate tasks in Public Subnets with `SG_ECS` blocking all direct internet access (only `SG_ALB` can reach ports `3000`/`5000`). That avoids NAT Gateway charges while still keeping containers isolated behind the ALB.
- **Optional Private-Subnet Mode (`--with-nat`):** If your evaluator strictly requires ECS tasks inside Private Subnets, run `./02-vpc-setup.sh --with-nat` and run `./04-cleanup.sh` immediately after capturing screenshots!

## AWS Console vs AWS CLI Summary
- **CLI Automated:** ECR repo creation, Docker push, VPC, Subnets, IGW, Route Tables, Security Groups, ALB, Target Groups, ECS Cluster, Task Definitions, Services.
- **AWS Console Checkpoints (Capture Screenshots Here):**
  1. **ECR -> Repositories:** Verify both repositories and `:latest` image digests.
  2. **VPC -> Your VPCs / Subnets / Route Tables / Security Groups:** Capture topology and CIDR blocks.
  3. **EC2 -> Load Balancers / Target Groups:** Confirm both target groups show `Healthy`.
  4. **ECS -> Clusters -> Services -> Tasks:** Confirm `RUNNING` status for both tasks.
