#!/usr/bin/env bash
set -euo pipefail

# Task 2: Separate EC2 - Backend Instance Setup (Ubuntu 22.04 / 24.04 LTS)
APP_DIR="/home/ubuntu/AWS_DishaKumawat"

echo "[1/4] Installing Python 3, pip, venv..."
sudo apt-get update -y
sudo apt-get install -y python3 python3-pip python3-venv curl git

echo "[2/4] Creating Python virtual environment and installing dependencies..."
cd "${APP_DIR}/backend"
python3 -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
deactivate

echo "[3/4] Writing backend .env..."
cat << 'EOF' > "${APP_DIR}/backend/.env"
HOST=0.0.0.0
PORT=5000
APP_ENV=production
DEPLOYMENT_MODE=separate-ec2
FLASK_DEBUG=false
CORS_ORIGINS=*
APP_MESSAGE=Hello from Dedicated Backend EC2 (Gunicorn + Flask)!
EOF

echo "[4/4] Installing and starting flask-backend systemd service..."
sudo cp "${APP_DIR}/deployment/separate-ec2/flask-backend.service" /etc/systemd/system/flask-backend.service
sudo systemctl daemon-reload
sudo systemctl enable flask-backend
sudo systemctl restart flask-backend

echo "=================================================="
echo "Backend EC2 setup complete!"
echo "Local test: curl http://127.0.0.1:5000/api/health"
echo "Private IP: $(hostname -I | awk '{print $1}')"
echo "=================================================="
