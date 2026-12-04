# Task 2: Separate EC2 Deployment Guide (Backend EC2 + Frontend EC2)

## Architecture Flow
`User Browser -> Frontend EC2 Public IP (Port 80 Nginx -> Port 3000 Express) -> Backend EC2 Private IP (Port 5000 Gunicorn + Flask)`

## Step 1: Launch Two Ubuntu EC2 Instances in the Same VPC
1. **Backend EC2:** `AWS_DishaKumawat-Backend-EC2` (`t2.micro`/`t3.micro`, Ubuntu 24.04 LTS, attach `sg-backend-ec2`)
2. **Frontend EC2:** `AWS_DishaKumawat-Frontend-EC2` (`t2.micro`/`t3.micro`, Ubuntu 24.04 LTS, attach `sg-frontend-ec2`)

Note down:
- `BACKEND_PUBLIC_IP` (for SSH only)
- `BACKEND_PRIVATE_IP` (e.g., `172.31.x.x` — used by Frontend EC2)
- `FRONTEND_PUBLIC_IP` (for SSH and public browser URL)

## Step 2: Configure Security Groups
Refer to `deployment/separate-ec2/security-groups.md`. Make sure `sg-backend-ec2` allows Inbound TCP `5000` from source `sg-frontend-ec2`.

## Step 3: Deploy Backend EC2
```powershell
ssh -i "$env:USERPROFILE\Downloads\disha-aws-key.pem" ubuntu@<BACKEND_PUBLIC_IP>
```
Inside Backend EC2:
```bash
git clone <YOUR_GITHUB_REPO_URL> AWS_DishaKumawat
cd AWS_DishaKumawat
chmod +x deployment/separate-ec2/backend-setup.sh
./deployment/separate-ec2/backend-setup.sh
curl http://127.0.0.1:5000/api/health
```

## Step 4: Deploy Frontend EC2
```powershell
ssh -i "$env:USERPROFILE\Downloads\disha-aws-key.pem" ubuntu@<FRONTEND_PUBLIC_IP>
```
Inside Frontend EC2:
```bash
git clone <YOUR_GITHUB_REPO_URL> AWS_DishaKumawat
cd AWS_DishaKumawat
chmod +x deployment/separate-ec2/frontend-setup.sh
./deployment/separate-ec2/frontend-setup.sh <BACKEND_PRIVATE_IP>
```

## Step 5: Verify Inter-Instance Communication
Run on **Frontend EC2**:
```bash
# Direct private IP test from Frontend EC2 -> Backend EC2
curl http://<BACKEND_PRIVATE_IP>:5000/api/health

# Full stack test via Express + Nginx
curl http://127.0.0.1/api/proxy/health
curl http://127.0.0.1/api/proxy/message
```
Open `http://<FRONTEND_PUBLIC_IP>` in your browser!
