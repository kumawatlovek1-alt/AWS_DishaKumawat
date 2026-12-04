# Deployment Screenshots Checklist (`AWS_DishaKumawat`)

Capture real screenshots from your own AWS Console, Windows PowerShell, and web browser during deployment. Save each screenshot inside this `screenshots/` folder using the filenames below, then embed or link them in `documentation/AWS_Deployment_Report.md`.

> **Important:** Never fabricate or edit fake screenshots. Every screenshot must reflect an actual running service in your AWS account.

---

## Task 1 — Single EC2 Deployment

- [ ] `task1-01-ec2-instance-details.png` — AWS EC2 Console showing the running Ubuntu instance, instance type (`t2.micro`/`t3.micro`), and Public IPv4 address.
- [ ] `task1-02-ssh-connection.png` — Windows PowerShell terminal showing successful `ssh -i ... ubuntu@<IP>` connection into the Ubuntu EC2 server.
- [ ] `task1-03-installation-commands.png` — Terminal output showing Python, Node.js, and `./deployment/single-ec2/setup.sh` dependency installation.
- [ ] `task1-04-flask-running.png` — Output of `sudo systemctl status flask-backend` and `curl http://127.0.0.1:5000/api/health`.
- [ ] `task1-05-express-running.png` — Output of `sudo systemctl status express-frontend` (or `pm2 status`) showing Express running on port 3000.
- [ ] `task1-06-nginx-config.png` — Output of `sudo nginx -t` and `cat /etc/nginx/sites-available/aws_dishakumawat`.
- [ ] `task1-07-browser-app.png` — Web browser open to `http://<SINGLE_EC2_PUBLIC_IP>` displaying "Connected (Healthy)", backend message, and a submitted test entry.

---

## Task 2 — Separate EC2 Deployment

- [ ] `task2-01-backend-ec2-instance.png` — AWS EC2 Console showing `AWS_DishaKumawat-Backend-EC2` details (including Private IPv4).
- [ ] `task2-02-frontend-ec2-instance.png` — AWS EC2 Console showing `AWS_DishaKumawat-Frontend-EC2` details (including Public IPv4).
- [ ] `task2-03-security-groups.png` — Inbound rules of `sg-backend-ec2` showing TCP `5000` restricted to `sg-frontend-ec2`, and `sg-frontend-ec2` allowing HTTP `80`.
- [ ] `task2-04-backend-api-response.png` — Terminal output from Frontend EC2 running `curl http://<BACKEND_PRIVATE_IP>:5000/api/health` and `/api/message`.
- [ ] `task2-05-frontend-browser.png` — Web browser open to `http://<FRONTEND_EC2_PUBLIC_IP>` showing `separate-ec2` mode and live data from Backend EC2.

---

## Task 3 — Docker + ECR + ECS + VPC

- [ ] `task3-01-docker-build-output.png` — PowerShell output showing `docker build` / `docker compose build` succeeding for backend and frontend images.
- [ ] `task3-02-docker-containers-running.png` — Output of `docker ps` showing both containers `healthy` locally.
- [ ] `task3-03-ecr-repositories.png` — AWS ECR Console showing `aws-dishakumawat-backend` and `aws-dishakumawat-frontend` repositories.
- [ ] `task3-04-ecr-images-uploaded.png` — AWS ECR Console showing `:latest` image tags pushed to both repositories.
- [ ] `task3-05-vpc-details.png` — AWS VPC Console showing `AWS_DishaKumawat-VPC` (`10.0.0.0/16`) and Internet Gateway attached.
- [ ] `task3-06-subnets.png` — AWS VPC Subnets Console showing 2 Public Subnets (`10.0.1.0/24`, `10.0.2.0/24`) and 2 Private Subnets (`10.0.11.0/24`, `10.0.12.0/24`).
- [ ] `task3-07-security-groups.png` — AWS Security Groups showing `AWS_DishaKumawat-ALB-SG` and `AWS_DishaKumawat-ECS-Tasks-SG`.
- [ ] `task3-08-ecs-cluster.png` — AWS ECS Console showing `aws-dishakumawat-cluster` active.
- [ ] `task3-09-ecs-task-definitions.png` — AWS ECS Task Definitions showing `aws-dishakumawat-backend` and `aws-dishakumawat-frontend`.
- [ ] `task3-10-ecs-services.png` — AWS ECS Cluster Services tab showing both services with `1/1 Running tasks`.
- [ ] `task3-11-running-containers.png` — AWS ECS Tasks tab showing both Fargate tasks in `RUNNING` state and ALB Target Groups `Healthy`.
- [ ] `task3-12-final-application-url.png` — Web browser open to `http://<ALB_DNS_NAME>` showing `ecs-fargate` mode and successful `POST /api/submit` verification.
