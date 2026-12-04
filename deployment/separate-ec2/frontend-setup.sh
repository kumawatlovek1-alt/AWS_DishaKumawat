#!/usr/bin/env bash
set -euo pipefail

# Task 2: Separate EC2 - Frontend Instance Setup (Ubuntu 22.04 / 24.04 LTS)
# Usage: ./frontend-setup.sh <BACKEND_PRIVATE_IP>

if [ $# -lt 1 ]; then
  echo "Usage: $0 <BACKEND_PRIVATE_IP>"
  echo "Example: $0 172.31.24.105"
  exit 1
fi

BACKEND_PRIVATE_IP="$1"
APP_DIR="/home/ubuntu/AWS_DishaKumawat"

echo "[1/5] Installing Node.js 20 LTS and Nginx..."
sudo apt-get update -y
sudo apt-get install -y nginx curl git
if ! command -v node >/dev/null 2>&1; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
  sudo apt-get install -y nodejs
fi

echo "[2/5] Installing Express frontend dependencies..."
cd "${APP_DIR}/frontend"
npm install --omit=dev

echo "[3/5] Writing frontend .env with BACKEND_URL=http://${BACKEND_PRIVATE_IP}:5000..."
cat << EOF > "${APP_DIR}/frontend/.env"
HOST=0.0.0.0
PORT=3000
DEPLOYMENT_MODE=separate-ec2
BACKEND_URL=http://${BACKEND_PRIVATE_IP}:5000
REQUEST_TIMEOUT_MS=5000
EOF

echo "[4/5] Configuring systemd service for Express frontend..."
sudo cp "${APP_DIR}/deployment/separate-ec2/express-frontend.service" /etc/systemd/system/express-frontend.service
sudo systemctl daemon-reload
sudo systemctl enable express-frontend
sudo systemctl restart express-frontend

echo "[5/5] Configuring Nginx reverse proxy..."
sudo cp "${APP_DIR}/deployment/separate-ec2/nginx-frontend.conf" /etc/nginx/sites-available/aws_dishakumawat_frontend
sudo ln -sf /etc/nginx/sites-available/aws_dishakumawat_frontend /etc/nginx/sites-enabled/aws_dishakumawat_frontend
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl restart nginx

echo "=================================================="
echo "Frontend EC2 setup complete!"
echo "Backend Target: http://${BACKEND_PRIVATE_IP}:5000"
echo "Test communication: curl http://127.0.0.1/api/proxy/health"
echo "=================================================="
