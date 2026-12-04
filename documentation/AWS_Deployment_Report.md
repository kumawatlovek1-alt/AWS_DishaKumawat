# AWS Cloud Deployment Assignment Report

**Project Name:** `AWS_DishaKumawat`  
**Prepared By:** Disha Kumawat  
**Target Environment:** Amazon Web Services (AWS)  
**Client Workstation:** Windows 11, Windows PowerShell, Visual Studio Code, GitHub  

---

## 1. Project Introduction

Modern cloud-native web applications separate presentation concerns from business logic and API processing. This project implements a complete two-tier full-stack web application consisting of a **Python Flask** REST API backend (served in production via **Gunicorn**) and a **Node.js / Express.js** frontend application server.

To demonstrate progressive cloud infrastructure maturity on Amazon Web Services (AWS), the same application is deployed and verified across three distinct architectures: a single monolithic Amazon EC2 server, a decoupled two-instance EC2 architecture using private VPC networking, and a containerized microservices deployment using Docker, Amazon ECR, Amazon ECS (Fargate), an Application Load Balancer (ALB), and a custom Amazon VPC.

---

## 2. Assignment Objectives

1. **Full-Stack Application Engineering:** Build a responsive Express.js frontend and a production-ready Flask REST API supporting `/api/health`, `/api/message`, and `POST /api/submit` with input validation, structured error handling, and environment variable configuration.
2. **Task 1 — Single EC2 Deployment:** Provision one Ubuntu EC2 instance running both Flask (Gunicorn) and Express behind an Nginx reverse proxy managed by `systemd` (with an optional PM2 configuration).
3. **Task 2 — Separate EC2 Deployment:** Decouple the application onto two dedicated EC2 instances, restricting Flask backend access strictly to the Frontend EC2 Security Group over VPC Private IPv4 networking.
4. **Task 3 — Docker, ECR, ECS & VPC Deployment:** Containerize both tiers with Docker, push images to Amazon ECR, design a multi-AZ VPC with public and private subnets, and deploy services on AWS ECS Fargate fronted by an Application Load Balancer.
5. **Security, Cost Control & Documentation:** Follow AWS Free Tier best practices, enforce least-privilege Security Groups, document troubleshooting steps, and provide clean resource teardown scripts.

---

## 3. Tools and Technologies

| Layer / Category | Technology / Service | Purpose |
|---|---|---|
| **Backend Runtime** | Python 3.11, Flask 3.1, Gunicorn 23.0 | REST API endpoints, validation, WSGI production server |
| **Frontend Runtime** | Node.js 20 LTS, Express.js 4.21 | Responsive HTML/CSS/JS UI and server-side API proxy (`/api/proxy/*`) |
| **Reverse Proxy** | Nginx | Port 80 HTTP entry point and proxy forwarding on EC2 |
| **Process Management** | `systemd` / PM2 | Automatic startup and crash recovery on Ubuntu EC2 |
| **Containerization** | Docker, Docker Compose | Reproducible multi-stage/non-root containers and local orchestration |
| **AWS Compute** | Amazon EC2 (`t2.micro`/`t3.micro`), ECS Fargate | Virtual machines (Tasks 1–2) and serverless containers (Task 3) |
| **AWS Networking** | Amazon VPC, Subnets, IGW, Route Tables, ALB, Security Groups | Network isolation, routing, and HTTP load balancing |
| **AWS Registry & Logs** | Amazon ECR, Amazon CloudWatch Logs | Private container registry and centralized task logs |
| **Developer Tooling** | Windows 11, PowerShell, VS Code, Git, GitHub, AWS CLI v2 | Local coding, version control, SSH/SCP, and infrastructure automation |

---

## 4. Project Architecture

### 4.1 Task 1 Architecture (Single EC2)
```text
[User Browser] --HTTP:80--> [Nginx Reverse Proxy] --127.0.0.1:3000--> [Express Frontend]
                                                                            |
                                                                 http://127.0.0.1:5000
                                                                            v
                                                                 [Gunicorn + Flask API]
```

### 4.2 Task 2 Architecture (Separate EC2)
```text
[User Browser] --HTTP:80--> [Frontend EC2 Public IP]
                              (Nginx:80 -> Express:3000)
                                    |
                   VPC Private IP (Port 5000, allowed via sg-frontend-ec2)
                                    v
                            [Backend EC2 Private IP]
                              (Gunicorn + Flask:5000)
```

### 4.3 Task 3 Architecture (Docker + ECR + ECS + VPC)
```text
[User Browser]
      | HTTP:80
      v
[Application Load Balancer (Public Subnets 10.0.1.0/24, 10.0.2.0/24)]
  |-- Path /api/health, /api/message, /api/submit --> [Backend Target Group :5000] --> [ECS Fargate Backend]
  |-- Default /*                                  --> [Frontend Target Group :3000] -> [ECS Fargate Frontend]
                                                            |
                                              BACKEND_URL=http://<ALB_DNS>
```

*Why Express Proxies Requests (`/api/proxy/*`):* In Task 2 and Task 3, the Flask backend runs behind private networking or restricted Security Groups where a student's laptop browser cannot reach port `5000` directly. By routing browser API calls through Express `/api/proxy/*`, the Express server performs server-to-server HTTP requests over `BACKEND_URL` securely.

---

## 5. Application Folder Structure

```text
AWS_DishaKumawat/
├── backend/
│   ├── app.py
│   ├── requirements.txt
│   ├── gunicorn.conf.py
│   ├── .env.example
│   ├── Dockerfile
│   └── .dockerignore
├── frontend/
│   ├── server.js
│   ├── package.json
│   ├── .env.example
│   ├── Dockerfile
│   ├── .dockerignore
│   └── public/
│       ├── index.html
│       ├── styles.css
│       └── app.js
├── docker/
│   ├── docker-compose.yml
│   └── .env.example
├── deployment/
│   ├── single-ec2/
│   │   ├── setup.sh
│   │   ├── flask-backend.service
│   │   ├── express-frontend.service
│   │   ├── ecosystem.config.cjs
│   │   ├── nginx.conf
│   │   └── README.md
│   ├── separate-ec2/
│   │   ├── backend-setup.sh
│   │   ├── frontend-setup.sh
│   │   ├── flask-backend.service
│   │   ├── express-frontend.service
│   │   ├── nginx-frontend.conf
│   │   ├── security-groups.md
│   │   └── README.md
│   └── ecs-ecr-vpc/
│       ├── 01-ecr-push.ps1
│       ├── 01-ecr-push.sh
│       ├── 02-vpc-setup.sh
│       ├── 03-ecs-deploy.sh
│       ├── 04-cleanup.sh
│       ├── backend-task-definition.json
│       ├── frontend-task-definition.json
│       └── README.md
├── documentation/
│   └── AWS_Deployment_Report.md
├── screenshots/
│   └── README.md
├── .gitignore
└── README.md
```

---

## 6. Local Application Setup

1. **Backend Initialization (Windows PowerShell):**
   ```powershell
   cd AWS_DishaKumawat\backend
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   Copy-Item .env.example .env
   python app.py
   ```
2. **Frontend Initialization (New PowerShell Window):**
   ```powershell
   cd AWS_DishaKumawat\frontend
   npm install
   Copy-Item .env.example .env
   npm start
   ```
3. **Verification:** Navigate to `http://localhost:3000`. Verify that the Backend Connection panel reports `Connected (Healthy)`, inspect `/api/health` and `/api/message` JSON payloads, and submit a test entry via `POST /api/submit`.

---

## 7. Single EC2 Deployment (Task 1)

### 7.1 Instance Provisioning
- **AMI:** Ubuntu Server 24.04 LTS (64-bit x86)
- **Instance Type:** `t2.micro` or `t3.micro` (Free Tier)
- **Storage:** 8–16 GB gp3 EBS volume
- **Key Pair:** `.pem` downloaded locally to Windows

### 7.2 SSH Connection & Upload (Windows PowerShell)
```powershell
icacls "$env:USERPROFILE\Downloads\disha-aws-key.pem" /inheritance:r /grant:r "$($env:USERNAME):(R)"
ssh -i "$env:USERPROFILE\Downloads\disha-aws-key.pem" ubuntu@<SINGLE_EC2_PUBLIC_IP>
```

### 7.3 Server Installation & Configuration
On the EC2 instance:
```bash
git clone <YOUR_GITHUB_REPO_URL> AWS_DishaKumawat
cd AWS_DishaKumawat
chmod +x deployment/single-ec2/setup.sh
./deployment/single-ec2/setup.sh
```
The `setup.sh` script installs Python 3, `python3-venv`, Node.js 20 LTS, and Nginx; creates a virtual environment for Flask + Gunicorn; installs Express dependencies; enables `flask-backend.service` and `express-frontend.service`; and activates `/etc/nginx/sites-available/aws_dishakumawat`.

### 7.4 Verification Commands
```bash
sudo systemctl status flask-backend express-frontend nginx --no-pager
curl http://127.0.0.1:5000/api/health
curl http://127.0.0.1/api/proxy/health
```

---

## 8. Separate EC2 Deployment (Task 2)

### 8.1 Two-Instance Provisioning
- **Backend EC2 (`AWS_DishaKumawat-Backend-EC2`):** Hosts Python Flask + Gunicorn on port `5000`. Note its **Private IPv4** (e.g., `172.31.x.x`).
- **Frontend EC2 (`AWS_DishaKumawat-Frontend-EC2`):** Hosts Node.js Express on port `3000` and Nginx on port `80`. Note its **Public IPv4**.

### 8.2 Backend EC2 Deployment
```bash
git clone <YOUR_GITHUB_REPO_URL> AWS_DishaKumawat
cd AWS_DishaKumawat
chmod +x deployment/separate-ec2/backend-setup.sh
./deployment/separate-ec2/backend-setup.sh
```

### 8.3 Frontend EC2 Deployment
```bash
git clone <YOUR_GITHUB_REPO_URL> AWS_DishaKumawat
cd AWS_DishaKumawat
chmod +x deployment/separate-ec2/frontend-setup.sh
./deployment/separate-ec2/frontend-setup.sh <BACKEND_PRIVATE_IP>
```
`frontend-setup.sh` configures `BACKEND_URL=http://<BACKEND_PRIVATE_IP>:5000` in `frontend/.env` and configures Nginx to forward port `80` traffic to Express (`127.0.0.1:3000`).

### 8.4 Public vs Private IP Rationale
Using the Backend's **Private IP** ensures that API traffic remains inside the AWS VPC backbone and never traverses the public internet. Only the Frontend EC2 requires public HTTP exposure on port `80`.

---

## 9. Docker Configuration

Both tiers are containerized with non-root runtime users, minimal base images (`python:3.11-slim` and `node:20-alpine`), `.dockerignore` exclusions, and container `HEALTHCHECK` directives.

- **Local Multi-Container Test:**
  ```powershell
  cd AWS_DishaKumawat\docker
  docker compose up --build -d
  docker ps
  ```
- **Verification:** `docker ps` confirms `(healthy)` status on both `aws_dishakumawat_backend` and `aws_dishakumawat_frontend`, and `http://localhost:3000` connects to `http://backend:5000` over the `app-network` Docker bridge network.

---

## 10. Amazon ECR Configuration

Two private repositories are created in the target region (default `ap-south-1`):
- `aws-dishakumawat-backend`
- `aws-dishakumawat-frontend`

From the project root in Windows PowerShell:
```powershell
.\deployment\ecs-ecr-vpc\01-ecr-push.ps1
```
This script retrieves the AWS Account ID (`aws sts get-caller-identity`), creates both ECR repositories with `scanOnPush=true`, authenticates Docker via `aws ecr get-login-password`, builds both images, tags them with `:latest`, and pushes them to ECR.

---

## 11. Amazon VPC Configuration

Executed via `deployment/ecs-ecr-vpc/02-vpc-setup.sh`:
- **VPC CIDR:** `10.0.0.0/16` (`AWS_DishaKumawat-VPC`) with DNS support and DNS hostnames enabled.
- **Public Subnets:** `10.0.1.0/24` (AZ-a) and `10.0.2.0/24` (AZ-b) attached to `AWS_DishaKumawat-Public-RT` routing `0.0.0.0/0` through `AWS_DishaKumawat-IGW`.
- **Private Subnets:** `10.0.11.0/24` (AZ-a) and `10.0.12.0/24` (AZ-b) attached to `AWS_DishaKumawat-Private-RT`.
- **NAT Gateway Cost Analysis:** A NAT Gateway costs approximately `$0.045/hour` (~`$32.40/month`) plus `$0.045/GB` data processing and is **not Free Tier eligible**. By default, `02-vpc-setup.sh` provisions the full public/private subnet topology without a NAT Gateway and runs Fargate tasks with strict Security Group isolation (`SG_ECS` allows traffic only from `SG_ALB`). Passing `--with-nat` provisions an Elastic IP and NAT Gateway if private-subnet egress is required for verification.

---

## 12. Amazon ECS & ALB Configuration

Executed via `deployment/ecs-ecr-vpc/03-ecs-deploy.sh`:
1. **IAM Role:** Ensures `ecsTaskExecutionRole` has `AmazonECSTaskExecutionRolePolicy` for ECR pulls and CloudWatch Logs.
2. **Application Load Balancer:** `aws-dishakumawat-alb` (internet-facing, port 80) across both Public Subnets.
3. **Target Groups:**
   - `tg-dishakumawat-frontend` (port `3000`, health check `/health`)
   - `tg-dishakumawat-backend` (port `5000`, health check `/api/health`)
4. **Listener Rules:** Path rules `/api/health`, `/api/message`, `/api/submit`, and `/api/submissions` route to `tg-dishakumawat-backend`; default `/*` routes to `tg-dishakumawat-frontend`.
5. **ECS Cluster & Services:** `aws-dishakumawat-cluster` runs `aws-dishakumawat-backend-svc` and `aws-dishakumawat-frontend-svc` on AWS Fargate (`256` CPU / `512` MB RAM) with `BACKEND_URL=http://<ALB_DNS>`.

---

## 13. Security Group Configuration

| Task | Security Group | Inbound Rules | Outbound Rules |
|---|---|---|---|
| **Task 1** | `sg-single-ec2` | TCP `80` (`0.0.0.0/0`), TCP `22` (`My IP`) | All (`0.0.0.0/0`) |
| **Task 2** | `sg-frontend-ec2` | TCP `80` (`0.0.0.0/0`), TCP `22` (`My IP`) | All (`0.0.0.0/0`) |
| **Task 2** | `sg-backend-ec2` | TCP `5000` (`sg-frontend-ec2`), TCP `22` (`My IP`) | All (`0.0.0.0/0`) |
| **Task 3** | `AWS_DishaKumawat-ALB-SG` | TCP `80` (`0.0.0.0/0`) | All (`0.0.0.0/0`) |
| **Task 3** | `AWS_DishaKumawat-ECS-Tasks-SG` | TCP `3000` & `5000` (`AWS_DishaKumawat-ALB-SG`) | All (`0.0.0.0/0`) |

---

## 14. Application Testing and Verification

After each deployment, verify all four functional checks:
1. `GET /api/health` returns HTTP `200` with `"status": "healthy"`, uptime, and backend hostname.
2. `GET /api/message` returns HTTP `200` with `"deployment_mode"` matching the active environment.
3. `POST /api/submit` with valid JSON returns HTTP `201` and increments recorded submissions; invalid input returns HTTP `400` with a descriptive validation error.
4. Opening the public URL in a web browser renders `Connected (Healthy)` and updates the Recent Submissions list immediately.

---

## 15. Troubleshooting

| Issue Observed | Probable Cause | Resolution |
|---|---|---|
| `Connection refused` on port 5000 | Gunicorn/Flask not running or wrong `BACKEND_URL` | Check `sudo systemctl status flask-backend` and verify `frontend/.env` |
| Express shows `502 Bad Gateway` / Disconnected | Security Group blocks port 5000 in Task 2 | Allow TCP `5000` from `sg-frontend-ec2` in `sg-backend-ec2` |
| Nginx returns `502 Bad Gateway` | Express service crashed or stopped | Run `sudo journalctl -u express-frontend -n 50` and restart service |
| ECS Task fails with `ResourceInitializationError` | Task in private subnet without NAT Gateway or missing IAM role | Verify `ecsTaskExecutionRole` and subnet route table Internet/NAT access |
| `Permission denied (publickey)` on SSH | Wrong `.pem` permissions or wrong username (`ec2-user` vs `ubuntu`) | Use `ubuntu@<IP>` for Ubuntu AMIs and run `icacls` permission command |

---

## 16. Screenshots with Captions and Explanations

> **Note:** Replace each placeholder below with the actual screenshot captured during your deployment (`screenshots/`).

### 16.1 Task 1 — Single EC2 Screenshots
- **[Screenshot Placeholder 1.1]** `../screenshots/task1-01-ec2-instance-details.png` — *EC2 Console showing running Single EC2 Ubuntu instance and Public IPv4 address.*
- **[Screenshot Placeholder 1.2]** `../screenshots/task1-02-ssh-connection.png` — *Windows PowerShell SSH connection established to Ubuntu EC2.*
- **[Screenshot Placeholder 1.3]** `../screenshots/task1-03-installation-commands.png` — *Execution of `setup.sh` installing Python, Node.js, and Nginx.*
- **[Screenshot Placeholder 1.4]** `../screenshots/task1-04-flask-running.png` — *Active `flask-backend` systemd service and `/api/health` curl response.*
- **[Screenshot Placeholder 1.5]** `../screenshots/task1-05-express-running.png` — *Active `express-frontend` systemd service running on port 3000.*
- **[Screenshot Placeholder 1.6]** `../screenshots/task1-06-nginx-config.png` — *Verified Nginx reverse proxy configuration (`nginx -t`).*
- **[Screenshot Placeholder 1.7]** `../screenshots/task1-07-browser-app.png` — *Application loaded in browser via Single EC2 Public IP.*

### 16.2 Task 2 — Separate EC2 Screenshots
- **[Screenshot Placeholder 2.1]** `../screenshots/task2-01-backend-ec2-instance.png` — *Backend EC2 instance summary showing Private IPv4 address.*
- **[Screenshot Placeholder 2.2]** `../screenshots/task2-02-frontend-ec2-instance.png` — *Frontend EC2 instance summary showing Public IPv4 address.*
- **[Screenshot Placeholder 2.3]** `../screenshots/task2-03-security-groups.png` — *Security Group inbound rules restricting port 5000 to Frontend SG.*
- **[Screenshot Placeholder 2.4]** `../screenshots/task2-04-backend-api-response.png` — *Curl verification from Frontend EC2 to Backend EC2 Private IP.*
- **[Screenshot Placeholder 2.5]** `../screenshots/task2-05-frontend-browser.png` — *Browser UI displaying `separate-ec2` backend response.*

### 16.3 Task 3 — Docker, ECR, ECS & VPC Screenshots
- **[Screenshot Placeholder 3.1]** `../screenshots/task3-01-docker-build-output.png` — *Docker build logs for backend and frontend images.*
- **[Screenshot Placeholder 3.2]** `../screenshots/task3-02-docker-containers-running.png` — *Local `docker ps` showing healthy containers.*
- **[Screenshot Placeholder 3.3]** `../screenshots/task3-03-ecr-repositories.png` — *Amazon ECR repositories created in AWS Console.*
- **[Screenshot Placeholder 3.4]** `../screenshots/task3-04-ecr-images-uploaded.png` — *ECR `:latest` images pushed for both services.*
- **[Screenshot Placeholder 3.5]** `../screenshots/task3-05-vpc-details.png` — *Custom VPC `10.0.0.0/16` and Internet Gateway configuration.*
- **[Screenshot Placeholder 3.6]** `../screenshots/task3-06-subnets.png` — *Public and Private subnets across two Availability Zones.*
- **[Screenshot Placeholder 3.7]** `../screenshots/task3-07-security-groups.png` — *ALB and ECS Task Security Groups.*
- **[Screenshot Placeholder 3.8]** `../screenshots/task3-08-ecs-cluster.png` — *Active ECS Fargate Cluster.*
- **[Screenshot Placeholder 3.9]** `../screenshots/task3-09-ecs-task-definitions.png` — *Registered backend and frontend ECS task definitions.*
- **[Screenshot Placeholder 3.10]** `../screenshots/task3-10-ecs-services.png` — *ECS services reporting `1/1` running tasks.*
- **[Screenshot Placeholder 3.11]** `../screenshots/task3-11-running-containers.png` — *ECS task details and healthy ALB Target Groups.*
- **[Screenshot Placeholder 3.12]** `../screenshots/task3-12-final-application-url.png` — *Final deployed application accessible via ALB DNS URL.*

---

## 17. Deployed Application URLs

- **Task 1 (Single EC2):** `<PENDING: http://<SINGLE_EC2_PUBLIC_IP>>`
- **Task 2 (Separate EC2):** `<PENDING: http://<FRONTEND_EC2_PUBLIC_IP>>`
- **Task 3 (ECS + ALB):** `<PENDING: http://<ALB_DNS_NAME>>`

---

## 18. GitHub Repository URL

- **Repository URL:** `<PENDING: https://github.com/<USERNAME>/AWS_DishaKumawat>`

---

## 19. Cost Management and Cleanup

To prevent unexpected AWS charges after testing and screenshot capture:
1. **EC2 Instances (Tasks 1 & 2):** Stop instances when idle or **Terminate** them once screenshots are saved. Note that stopped instances with attached EBS volumes still count toward 30 GB Free Tier EBS limits, and public IPv4 addresses incur ~$0.005/hour while running.
2. **Task 3 Resources (ECS, ALB, ECR, VPC):** Execute `./deployment/ecs-ecr-vpc/04-cleanup.sh` immediately after verification. This deletes ECS services, ALB, Target Groups, ECS cluster, NAT Gateway / Elastic IP (if created), ECR repositories, Security Groups, Subnets, Route Tables, IGW, and VPC.
3. **Billing Verification:** Confirm `$0` ongoing usage in the AWS Billing & Cost Management Dashboard and verify zero active resources in EC2, ECS, Load Balancers, NAT Gateways, and Elastic IPs across the chosen region.

---

## 20. Conclusion

This assignment successfully demonstrates end-to-end deployment of a Python Flask and Express.js full-stack application across three progressively scalable AWS architectures. Starting from a single Ubuntu EC2 server with Nginx and `systemd`, evolving into a network-isolated two-instance EC2 topology, and culminating in containerized Fargate services orchestrated behind an Application Load Balancer in a custom VPC, the project establishes foundational competence in cloud networking, containerization, least-privilege security, and cost-aware AWS operations.
