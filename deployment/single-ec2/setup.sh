#!/usr/bin/env bash
set -euo pipefail

# Task 1: Single Ubuntu EC2 Setup Script (Ubuntu 22.04 / 24.04 LTS)
# Installs Python 3, pip, venv, Node.js 20 LTS, Nginx, and sets up systemd services.

APP_DIR="/home/ubuntu/AWS_DishaKumawat"

echo "[1/6] Updating Ubuntu packages..."
sudo apt-get update -y
sudo apt-get install -y python3 python3-pip python3-venv nginx curl git unzip

echo "[2/6] Installing Node.js 20 LTS..."
if ! command -v node >/dev/null 2>&1; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
  sudo apt-get install -y nodejs
fi

echo "Node version: $(node -v)"
echo "Python version: $(python3 --version)"

echo "[3/6] Installing Flask Backend & Gunicorn in virtual environment..."
cd "${APP_DIR}/backend"
python3 -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
deactivate

if [ ! -f "${APP_DIR}/backend/.env" ]; then
  cp "${APP_DIR}/backend/.env.example" "${APP_DIR}/backend/.env"
  sed -i 's/DEPLOYMENT_MODE=local/DEPLOYMENT_MODE=single-ec2/' "${APP_DIR}/backend/.env"
  sed -i 's/APP_ENV=development/APP_ENV=production/' "${APP_DIR}/backend/.env"
fi

echo "[4/6] Installing Express Frontend dependencies..."
cd "${APP_DIR}/frontend"
npm install --omit=dev

if [ ! -f "${APP_DIR}/frontend/.env" ]; then
  cp "${APP_DIR}/frontend/.env.example" "${APP_DIR}/frontend/.env"
  sed -i 's/DEPLOYMENT_MODE=local/DEPLOYMENT_MODE=single-ec2/' "${APP_DIR}/frontend/.env"
fi

echo "[5/6] Configuring systemd services..."
sudo cp "${APP_DIR}/deployment/single-ec2/flask-backend.service" /etc/systemd/system/flask-backend.service
sudo cp "${APP_DIR}/deployment/single-ec2/express-frontend.service" /etc/systemd/system/express-frontend.service

sudo systemctl daemon-reload
sudo systemctl enable flask-backend express-frontend
sudo systemctl restart flask-backend express-frontend

echo "[6/6] Configuring Nginx reverse proxy..."
sudo cp "${APP_DIR}/deployment/single-ec2/nginx.conf" /etc/nginx/sites-available/aws_dishakumawat
sudo ln -sf /etc/nginx/sites-available/aws_dishakumawat /etc/nginx/sites-enabled/aws_dishakumawat
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl restart nginx

echo "=================================================="
echo "Single EC2 setup complete!"
echo "Check status: sudo systemctl status flask-backend express-frontend nginx"
echo "Test locally: curl http://127.0.0.1/api/proxy/health"
echo "=================================================="
