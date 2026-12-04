# Task 1: Single Amazon EC2 Deployment Guide

This guide deploys both the **Flask Backend (Port 5000)** and **Express Frontend (Port 3000)** on a single **Ubuntu 22.04 / 24.04 LTS** EC2 instance behind **Nginx (Port 80)**.

## 1. Launch EC2 Instance (AWS Console)
- **Name:** `AWS_DishaKumawat-Single-EC2`
- **AMI:** Ubuntu Server 24.04 LTS (or 22.04 LTS), 64-bit (x86)
- **Instance Type:** `t2.micro` or `t3.micro` (Free Tier eligible)
- **Key Pair:** Create/select `.pem` key pair (save to `C:\Users\<YourUser>\Downloads\disha-aws-key.pem`)
- **Network:** Default VPC, Auto-assign public IP: **Enable**
- **Security Group (`sg-single-ec2`):**
  - Inbound: `SSH (22)` from `My IP`
  - Inbound: `HTTP (80)` from `0.0.0.0/0`
  - Inbound (optional for direct testing): `Custom TCP (3000)` and `Custom TCP (5000)` from `My IP`
  - Outbound: All traffic (`0.0.0.0/0`)

## 2. Connect from Windows PowerShell
```powershell
# Restrict key permissions (run once in PowerShell if SSH complains)
icacls "$env:USERPROFILE\Downloads\disha-aws-key.pem" /inheritance:r /grant:r "$($env:USERNAME):(R)"

# Connect to EC2
ssh -i "$env:USERPROFILE\Downloads\disha-aws-key.pem" ubuntu@<EC2_PUBLIC_IP>
```

## 3. Upload Project from Windows PowerShell
Option A — Git clone (Recommended):
```bash
# Run inside EC2 SSH session
git clone <YOUR_GITHUB_REPO_URL> AWS_DishaKumawat
```
Option B — SCP upload from Windows PowerShell (run in a local PowerShell window, excluding node_modules):
```powershell
scp -i "$env:USERPROFILE\Downloads\disha-aws-key.pem" -r C:\path\to\AWS_DishaKumawat ubuntu@<EC2_PUBLIC_IP>:/home/ubuntu/
```

## 4. Run Automated Setup Script on EC2
```bash
cd /home/ubuntu/AWS_DishaKumawat
chmod +x deployment/single-ec2/setup.sh
./deployment/single-ec2/setup.sh
```

## 5. Optional: Using PM2 Instead of systemd
```bash
sudo npm install -g pm2
sudo systemctl stop flask-backend express-frontend
pm2 start /home/ubuntu/AWS_DishaKumawat/deployment/single-ec2/ecosystem.config.cjs
pm2 save
pm2 startup
```

## 6. Verification & Testing Commands
```bash
# Check services
sudo systemctl status flask-backend --no-pager
sudo systemctl status express-frontend --no-pager
sudo systemctl status nginx --no-pager

# Test Flask backend locally on EC2
curl http://127.0.0.1:5000/api/health
curl http://127.0.0.1:5000/api/message

# Test Express + Nginx proxy locally on EC2
curl http://127.0.0.1/api/proxy/health
curl -X POST http://127.0.0.1/api/proxy/submit \
  -H "Content-Type: application/json" \
  -d '{"name":"Disha Kumawat","environment":"single-ec2","message":"Single EC2 verification passed"}'
```

Open `http://<EC2_PUBLIC_IP>` in your browser!
