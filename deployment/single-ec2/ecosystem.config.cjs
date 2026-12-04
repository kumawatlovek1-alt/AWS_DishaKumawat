// Optional PM2 configuration if you prefer PM2 over systemd on Single EC2
module.exports = {
  apps: [
    {
      name: "flask-backend",
      cwd: "/home/ubuntu/AWS_DishaKumawat/backend",
      script: "/home/ubuntu/AWS_DishaKumawat/backend/.venv/bin/gunicorn",
      args: "-c gunicorn.conf.py app:app",
      interpreter: "none",
      env: {
        PORT: "5000",
        APP_ENV: "production",
        DEPLOYMENT_MODE: "single-ec2-pm2"
      }
    },
    {
      name: "express-frontend",
      cwd: "/home/ubuntu/AWS_DishaKumawat/frontend",
      script: "server.js",
      env: {
        PORT: "3000",
        NODE_ENV: "production",
        DEPLOYMENT_MODE: "single-ec2-pm2",
        BACKEND_URL: "http://127.0.0.1:5000"
      }
    }
  ]
};
