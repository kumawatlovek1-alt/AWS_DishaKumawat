# Task 2: Security Group & IP Architecture

## 1. Why Private IP Is Used Between Frontend EC2 and Backend EC2
- **Security:** Backend port `5000` is never exposed to the public internet (`0.0.0.0/0`). Only the Frontend EC2 can reach the Backend EC2 over the AWS VPC internal network.
- **Reliability:** Inside the same VPC, traffic between private IPs stays on the AWS internal backbone (lower latency, zero public data transfer fees in the same AZ).
- **Important Note:** The Express server (`server.js`) calls `BACKEND_URL=http://<BACKEND_PRIVATE_IP>:5000` server-side via `/api/proxy/*`, so the user's browser only ever needs access to the Frontend EC2's Public IP on Port `80`.

## 2. Frontend Security Group (`sg-frontend-ec2`)
| Direction | Type | Protocol | Port | Source / Destination | Purpose |
|---|---|---|---|---|---|
| Inbound | HTTP | TCP | 80 | `0.0.0.0/0` | Public browser access via Nginx |
| Inbound | SSH | TCP | 22 | `<YOUR_MY_IP>/32` | Admin SSH from your Windows PC |
| Outbound | All traffic | All | All | `0.0.0.0/0` | Package installs & calling Backend EC2 on port 5000 |

## 3. Backend Security Group (`sg-backend-ec2`)
| Direction | Type | Protocol | Port | Source / Destination | Purpose |
|---|---|---|---|---|---|
| Inbound | Custom TCP | TCP | 5000 | `sg-frontend-ec2` (Security Group ID) | Allows Flask API calls ONLY from Frontend EC2 |
| Inbound | SSH | TCP | 22 | `<YOUR_MY_IP>/32` | Admin SSH from your Windows PC |
| Inbound (Optional Test) | Custom TCP | TCP | 5000 | `<YOUR_MY_IP>/32` | Only if testing `/api/health` directly from your browser/PowerShell |
| Outbound | All traffic | All | All | `0.0.0.0/0` | Ubuntu apt/pip package updates |
