# AWS_DishaKumawat — Full-Stack AWS Cloud Deployment Assignment

A production-ready full-stack web application built with a **Python Flask** REST API backend (served via **Gunicorn**) and a **Node.js / Express.js** frontend server, engineered and configured for three progressive AWS deployment architectures:

1. **Task 1:** Single Amazon EC2 Instance (Flask + Express + Nginx Reverse Proxy + systemd/PM2)
2. **Task 2:** Two Separate Amazon EC2 Instances (Dedicated Backend EC2 & Frontend EC2 communicating over VPC Private IP)
3. **Task 3:** Containerized Microservices on AWS (Docker + Docker Compose + Amazon ECR + Amazon ECS Fargate + Custom VPC + Application Load Balancer)

---

## Repository Links & Deployment URLs

| Resource | URL / Identifier |
|---|---|
| **GitHub Repository** | `<PENDING: Add your GitHub Repository URL after push>` |
| **Task 1 — Single EC2 URL** | `<PENDING: http://<SINGLE_EC2_PUBLIC_IP>>` |
| **Task 2 — Separate EC2 Frontend URL** | `<PENDING: http://<FRONTEND_EC2_PUBLIC_IP>>` |
| **Task 3 — ECS ALB URL** | `<PENDING: http://<ALB_DNS_NAME>>` |

---

## Project Structure

```text
AWS_DishaKumawat/
├── backend/
│   ├── app.py                   # Flask REST API (/api/health, /api/message, /api/submit, /api/submissions)
│   ├── requirements.txt         # Flask, flask-cors, gunicorn, python-dotenv
│   ├── gunicorn.conf.py         # Gunicorn production worker configuration
│   ├── .env.example             # Backend environment variable template
│   ├── Dockerfile               # Python 3.11-slim container with non-root user & healthcheck
│   └── .dockerignore
├── frontend/
│   ├── server.js                # Express.js server & backend API gateway (/api/proxy/*, /health)
│   ├── package.json             # Express & dotenv dependencies
│   ├── .env.example             # Frontend environment variable template
│   ├── Dockerfile               # Node 20-alpine container with non-root user & healthcheck
│   ├── .dockerignore
│   └── public/
│       ├── index.html           # Responsive verification dashboard UI
│       ├── styles.css           # Clean neutral UI styling
│       └── app.js               # Client-side API health, message, and submission logic
├── docker/
│   ├── docker-compose.yml       # Local multi-container orchestration with healthchecks
│   └── .env.example
├── deployment/
│   ├── single-ec2/              # Task 1: setup.sh, systemd services, PM2 config, Nginx config
│   ├── separate-ec2/            # Task 2: backend/frontend setup scripts, SG matrix, Nginx config
│   └── ecs-ecr-vpc/             # Task 3: ECR push scripts, VPC/ECS CLI scripts, task definitions, cleanup
├── documentation/
│   └── AWS_Deployment_Report.md # Complete 20-section formal assignment report
├── screenshots/
│   └── README.md                # Complete checklist of required deployment screenshots
├── .gitignore                   # Blocks .env, PEM keys, node_modules, venv, and zip archives
└── README.md
```

---

## Local Setup & Verification (Windows PowerShell)

### 1. Start the Flask Backend (Terminal 1)
```powershell
cd AWS_DishaKumawat\backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
python app.py
```
Verify backend:
```powershell
Invoke-RestMethod http://127.0.0.1:5000/api/health
Invoke-RestMethod http://127.0.0.1:5000/api/message
```

### 2. Start the Express Frontend (Terminal 2)
```powershell
cd AWS_DishaKumawat\frontend
npm install
Copy-Item .env.example .env
npm start
```
Open **`http://localhost:3000`** in your browser to verify live Frontend <-> Backend communication and test `POST /api/submit`.

### 3. Verify with Docker Compose (Optional Local Container Test)
```powershell
cd AWS_DishaKumawat\docker
docker compose up --build
```
Open **`http://localhost:3000`**, then press `Ctrl+C` and run `docker compose down`.

---

## Creating & Pushing to GitHub

1. Sign in to GitHub and click **New Repository** -> Name it `AWS_DishaKumawat` -> Keep it Public or Private -> Do **not** initialize with README (you already have one).
2. Run in PowerShell from inside `AWS_DishaKumawat`:
```powershell
git init
git add .
git status   # Confirm NO .env, *.pem, node_modules, or .venv files appear!
git commit -m "Initial commit: AWS_DishaKumawat Flask + Express AWS deployment project"
git branch -M main
git remote add origin https://github.com/<YOUR_USERNAME>/AWS_DishaKumawat.git
git push -u origin main
```

---

## Creating the Final Submission Archive (`AWS_DishaKumawat.zip`)

Run this Windows PowerShell command from the **parent directory** containing `AWS_DishaKumawat` (or stage a clean copy excluding `node_modules`, `.venv`, `__pycache__`, and `.env` secrets):

```powershell
# Run from the parent folder of AWS_DishaKumawat
$Source = ".\AWS_DishaKumawat"
$Staging = ".\AWS_DishaKumawat_Staging"
$ZipPath = ".\AWS_DishaKumawat.zip"

if (Test-Path $Staging) { Remove-Item $Staging -Recurse -Force }
if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }

robocopy $Source $Staging /E /XD node_modules .venv venv __pycache__ .git /XF .env *.pem *.ppk *.zip | Out-Null
Compress-Archive -Path "$Staging\*" -DestinationPath $ZipPath -Force
Remove-Item $Staging -Recurse -Force

Write-Host "Created clean archive: $ZipPath" -ForegroundColor Green
```

---

## Security & AWS Cost Guardrails
- Never commit `.env` files, `.pem` SSH keys, or AWS IAM credentials to GitHub or include them in the final ZIP.
- Stop EC2 instances and execute `deployment/ecs-ecr-vpc/04-cleanup.sh` immediately after capturing screenshots to avoid ongoing ALB, Fargate, NAT Gateway, and Public IPv4 charges.
