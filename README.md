# 🎬 CineVerse — Deploy a Production Web App on AWS

A full-stack movie discovery application deployed on AWS using production-grade architecture: **VPC + ALB + ASG + RDS + HTTPS**.

This is not a hello world app. CineVerse has user authentication, movie search, ratings, reviews, and watchlist — built specifically to demonstrate real-world AWS deployment patterns.

![Architecture](architecture.png)

---

## 📋 Table of Contents

- [Application Features](#-application-features)
- [Tech Stack](#-tech-stack)
- [Architecture Overview](#-architecture-overview)
- [File Structure](#-file-structure)
- [Deployment Options](#-deployment-options)
  - [Option 1: Single EC2 (Quick Start)](#option-1-single-ec2-quick-start)
  - [Option 2: Production AWS (VPC + ALB + ASG + RDS + HTTPS)](#option-2-production-aws-vpc--alb--asg--rds--https)
- [Auto Scaling Testing](#-auto-scaling-testing)
- [API Endpoints](#-api-endpoints)
- [Demo Accounts](#-demo-accounts)
- [Estimated AWS Costs](#-estimated-aws-costs)
- [Cleanup](#-cleanup)
- [Troubleshooting](#-troubleshooting)

---

## ✨ Application Features

| Feature | Description |
|---------|-------------|
| 🔐 Authentication | Register, login, logout with session cookies + bcrypt |
| 🎥 Movie Browsing | 30 movies with real TMDB posters and metadata |
| 🔍 Search & Filter | Search by title/director/cast, filter by genre, sort by rating/year |
| ⭐ Ratings & Reviews | Rate movies 1-10, write reviews, mark as helpful |
| 🔖 Watchlist | Save movies to personal watchlist |
| 🎬 Trailers | Embedded YouTube trailers on movie detail pages |
| 📱 Responsive | Netflix-inspired dark theme, works on all devices |

---

## 🛠 Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | HTML, CSS, JavaScript (single-file, Netflix-inspired UI) |
| Backend | Node.js, Express.js |
| Database | MySQL 8.0 (RDS in production) |
| Reverse Proxy | Nginx |
| Process Manager | systemd |
| Infrastructure | AWS VPC, ALB, ASG, RDS, ACM, Route 53 |

---

## 🏗 Architecture Overview

### Single EC2 (Development/Learning)

```
Browser → :80 (Nginx) → :3000 (Node.js) → MySQL (localhost)
```

### Production AWS

```
Internet
    │
Route 53 (DNS) ──── ACM (Free SSL)
    │
Application Load Balancer (Public Subnets)
    │                    │
    ▼                    ▼
EC2 (AZ-1)          EC2 (AZ-2)         ← Auto Scaling Group
Nginx → Node.js     Nginx → Node.js       (Min: 2, Max: 4)
    │                    │
    └────────┬───────────┘
             │
    RDS MySQL (Private Subnet)          ← Managed Database
```

**Security Groups Chain:**

```
Internet → ALB-SG (80, 443) → App-SG (80) → RDS-SG (3306)
           open to all         ALB only       App only
```

Each layer only trusts the layer above it — defense in depth.

---

## 📁 File Structure

```
cineverse/
├── app.js              # Node.js Express API (auth, movies, reviews, watchlist)
├── config.js           # Database & app configuration (edit this)
├── package.json        # Dependencies
├── init.sql            # Database schema + 30 movies + 5 users + reviews
├── setup.sh            # Production setup (Node.js + Nginx + systemd)
├── architecture.png    # AWS architecture diagram
├── public/
│   └── index.html      # CineVerse frontend (single-file)
└── README.md
```

---

## 🚀 Deployment Options

### Option 1: Single EC2 (Quick Start)

Deploy everything on one EC2 instance. Good for learning and demos.

**Launch EC2:**
- AMI: Ubuntu 22.04 LTS
- Type: t2.micro / t3.micro
- Security Group: Ports 22, 80

**Setup:**

```bash
# SSH into EC2
ssh -i key.pem ubuntu@<EC2-PUBLIC-IP>

# Clone repo
git clone https://github.com/<your-username>/cineverse.git
cd cineverse

# Install MySQL and import data
sudo apt update && sudo apt install mysql-server -y
sudo mysql < init.sql

# Update config
nano config.js
# Set DB_HOST to 'localhost'
# Set DB_USER to 'root'
# Set DB_PASS to '' (empty for fresh MySQL)

# Run setup (installs Node.js, Nginx, systemd)
bash setup.sh

# Restart after config change
sudo systemctl restart cineverse
```

Access: `http://<EC2-PUBLIC-IP>`

---

### Option 2: Production AWS (VPC + ALB + ASG + RDS + HTTPS)

Full production deployment. This is how real companies deploy.

#### Step 1: Create VPC

```
AWS Console → VPC → Create VPC → "VPC and more"
```

| Setting | Value |
|---------|-------|
| Name | cineverse |
| CIDR | 10.0.0.0/16 |
| AZs | 2 |
| Public subnets | 2 |
| Private subnets | 2 |
| NAT Gateway | In 1 AZ |

#### Step 2: Create Security Groups

**cineverse-alb-sg** (for Load Balancer)

| Port | Source | Purpose |
|------|--------|---------|
| 80 | 0.0.0.0/0 | HTTP |
| 443 | 0.0.0.0/0 | HTTPS |

**cineverse-app-sg** (for EC2 instances)

| Port | Source | Purpose |
|------|--------|---------|
| 80 | cineverse-alb-sg | Nginx from ALB only |
| 22 | Your IP | SSH (remove before AMI) |

**cineverse-rds-sg** (for Database)

| Port | Source | Purpose |
|------|--------|---------|
| 3306 | cineverse-app-sg | MySQL from App only |

#### Step 3: Create RDS MySQL

Create DB Subnet Group first (private subnets only), then:

| Setting | Value |
|---------|-------|
| Engine | MySQL 8.0 |
| Template | Free tier |
| DB identifier | cineverse-db |
| Master username | cineverse_admin |
| Instance class | db.t3.micro |
| Storage | 20 GB gp3 |
| VPC | cineverse-vpc |
| Public access | **No** |
| Security group | cineverse-rds-sg |
| Initial database | moviesdb |

Copy the **RDS Endpoint** after creation.

#### Step 4: Create AMI

Launch a temporary EC2 in a **public subnet**, then:

```bash
ssh -i key.pem ubuntu@<TEMP-EC2-IP>

# Clone and setup
git clone https://github.com/<your-username>/cineverse.git
cd cineverse

# Install MySQL client and import schema to RDS
sudo apt update && sudo apt install mysql-client -y
mysql -h <RDS-ENDPOINT> -u cineverse_admin -p moviesdb < init.sql

# Update config with RDS endpoint
nano config.js
# DB_HOST: '<RDS-ENDPOINT>'
# DB_USER: 'cineverse_admin'
# DB_PASS: '<your-rds-password>'

# Run production setup
bash setup.sh
sudo systemctl restart cineverse

# Verify
curl http://localhost/
# Should return the CineVerse HTML page

# Clean up for AMI
sudo apt clean
> ~/.bash_history && history -c
```

Create AMI: EC2 Console → Select instance → Actions → Image and templates → Create image → Name: `cineverse-app-v1`

Terminate the temporary EC2 after AMI is available.

#### Step 5: Create Target Group

| Setting | Value |
|---------|-------|
| Name | cineverse-tg |
| Protocol / Port | HTTP / 80 |
| VPC | cineverse-vpc |
| Health check path | / |
| Healthy threshold | 2 |
| Unhealthy threshold | 3 |
| Interval | 30 seconds |

#### Step 6: Create ALB

| Setting | Value |
|---------|-------|
| Name | cineverse-alb |
| Scheme | Internet-facing |
| Subnets | Public subnets (both AZs) |
| Security group | cineverse-alb-sg |
| Listener | HTTP:80 → cineverse-tg |

#### Step 7: Create Launch Template

| Setting | Value |
|---------|-------|
| Name | cineverse-lt |
| AMI | cineverse-app-v1 |
| Instance type | t3.micro |
| Security group | cineverse-app-sg |

#### Step 8: Create Auto Scaling Group

| Setting | Value |
|---------|-------|
| Name | cineverse-asg |
| Launch template | cineverse-lt |
| Subnets | **Private subnets** (both AZs) |
| Load balancer | cineverse-tg |
| Health check | ELB |
| Grace period | 120 seconds |
| Desired | 2 |
| Minimum | 2 |
| Maximum | 4 |
| Scaling policy | Target tracking, CPU 50% |

#### Step 9: HTTPS (Optional - requires domain)

1. **ACM:** Request public certificate for your domain
2. **ALB:** Add HTTPS:443 listener → Forward to cineverse-tg → Select ACM cert
3. **ALB:** Edit HTTP:80 listener → Redirect to HTTPS:443 (301)
4. **Route 53:** Create A record (Alias) → Route to cineverse-alb

Access: `https://cineverse.yourdomain.com`

---

## 🧪 Auto Scaling Testing

### Test 1: Self-Healing (Kill an Instance)

1. Open CineVerse in browser (via ALB URL)
2. Go to EC2 Console → Terminate one instance
3. **App keeps working** — ALB routes to the surviving instance
4. Check ASG Activity tab — new instance launching automatically
5. Within 2-3 minutes, back to 2 healthy instances

### Test 2: Scale-Out (CPU Stress)

Open multiple browser tabs and hit the app aggressively, or use:

```bash
# From your laptop - hammer the ALB with requests
for i in $(seq 1 10); do
  ab -n 10000 -c 100 http://cineverse-alb-xxxxx.elb.amazonaws.com/api/movies &
done
```

Or use the `/api/stress` endpoint (if added) from browser:

```
http://cineverse-alb-xxxxx.elb.amazonaws.com/api/stress?seconds=120
```

Watch the ASG Activity tab — new instances will launch when CPU exceeds 50%.

### Test 3: Scale-In

Stop the load. After cooldown period (~5 min), ASG terminates extra instances back to desired count of 2.

---

## 🔌 API Endpoints

### Authentication
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /api/auth/register | Create new account |
| POST | /api/auth/login | Login |
| POST | /api/auth/logout | Logout |
| GET | /api/auth/me | Get current user |

### Movies
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /api/movies | List movies (?genre, ?sort, ?search, ?page) |
| GET | /api/movies/:id | Movie details + reviews + similar |
| POST | /api/movies | Add movie (auth required) |
| DELETE | /api/movies/:id | Delete movie (auth required) |
| GET | /api/genres | List all genres |

### Reviews
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /api/movies/:id/reviews | Add/update review (auth required) |
| POST | /api/reviews/:id/helpful | Mark review as helpful |

### Watchlist
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /api/watchlist | User's watchlist (auth required) |
| POST | /api/watchlist/:movieId | Add to watchlist (auth required) |
| DELETE | /api/watchlist/:movieId | Remove from watchlist (auth required) |

### System
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /api/health | Health check (app + database) |
| GET | /api/stats | Platform statistics |

---

## 👤 Demo Accounts

| Email | Password | Name |
|-------|----------|------|
| max@example.com | password123 | Max Turner |
| sarah@example.com | password123 | Sarah Chen |
| raj@example.com | password123 | Raj Patel |
| alex@example.com | password123 | Alex Rivera |
| emma@example.com | password123 | Emma Wilson |

---

## 💰 Estimated AWS Costs

### Single EC2 (Option 1)

| Resource | Cost/Month |
|----------|-----------|
| EC2 t3.micro | ~$8 |
| **Total** | **~$8/month** |

### Production Setup (Option 2)

| Resource | Cost/Month |
|----------|-----------|
| EC2 (2x t3.micro) | ~$15 |
| RDS (db.t3.micro) | ~$13 |
| ALB | ~$18 |
| NAT Gateway (1 AZ) | ~$32 |
| Route 53 | ~$0.50 |
| **Total** | **~$80/month** |

> 💡 **Tip:** For demo/learning, set up and tear down within a few hours. Total cost: ~$2-3.

---

## 🧹 Cleanup

Delete resources in this order to avoid dependency errors:

1. Auto Scaling Group (terminates EC2 instances)
2. Launch Template
3. Application Load Balancer
4. Target Group
5. RDS Instance (skip final snapshot)
6. DB Subnet Group
7. NAT Gateway (wait 5 min)
8. Release Elastic IP
9. Security Groups (all 3)
10. VPC
11. ACM Certificate
12. Deregister AMI + Delete EBS Snapshot
13. Route 53 Record

---

## 🔧 Troubleshooting

**App not loading?**

```bash
sudo systemctl status cineverse
sudo journalctl -u cineverse -f
curl http://localhost/api/health
```

**Database connection failed?**

```bash
# Check config
cat config.js | grep DB_HOST

# Test RDS connectivity
mysql -h <RDS-ENDPOINT> -u cineverse_admin -p -e "SELECT 1;"
```

**Target Group shows unhealthy?**

- Verify App-SG allows port 80 from ALB-SG
- Verify Nginx is running: `sudo systemctl status nginx`
- Verify app responds: `curl http://localhost/`

**ASG instances not launching?**

- Check AMI exists and is in correct region
- Check Launch Template references correct AMI and Security Group
- Check private subnets have route to NAT Gateway

**ALB returning 503?**

- No healthy targets — check Target Group
- Instances still initializing — wait for health check grace period (120s)

---

## 📺 YouTube Video

This project is part of a full YouTube tutorial: **"Deploy a Production Web App on AWS (VPC + ALB + ASG + RDS + HTTPS)"**

Watch the full walkthrough: https://youtu.be/bfLCLPXiePk

---

## 📝 License

MIT — free to use for learning, teaching, and demos.

---

## 🙏 Credits

- Movie data from [TMDB](https://www.themoviedb.org/)
- UI inspired by Netflix
- Built for the DevOps community
