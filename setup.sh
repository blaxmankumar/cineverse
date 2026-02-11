#!/bin/bash
# =====================================================
# APPLICATION SERVER SETUP - Run on Server 2
# Production: Node.js + systemd + Nginx
# =====================================================

echo "=========================================="
echo "  CineVerse - App Server Setup"
echo "=========================================="

# Update system
sudo apt update && sudo apt upgrade -y

# Install Node.js 20
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt install nodejs nginx -y

echo ""
echo "Node.js version: $(node -v)"
echo "NPM version: $(npm -v)"

# Install app dependencies
npm install

# =====================================================
# CONFIGURE SYSTEMD SERVICE
# =====================================================
APP_DIR=$(pwd)

sudo tee /etc/systemd/system/cineverse.service > /dev/null << EOF
[Unit]
Description=CineVerse Application
After=network.target

[Service]
Type=simple
User=ubuntu
WorkingDirectory=${APP_DIR}
ExecStart=/usr/bin/node app.js
Restart=always
RestartSec=5
Environment=NODE_ENV=production
StandardOutput=append:/var/log/cineverse/app.log
StandardError=append:/var/log/cineverse/error.log

[Install]
WantedBy=multi-user.target
EOF

# Create log directory
sudo mkdir -p /var/log/cineverse
sudo chown ubuntu:ubuntu /var/log/cineverse

# Enable and start
sudo systemctl daemon-reload
sudo systemctl enable cineverse
sudo systemctl start cineverse

# =====================================================
# CONFIGURE NGINX REVERSE PROXY
# =====================================================
sudo tee /etc/nginx/sites-available/cineverse > /dev/null << 'NGINXEOF'
server {
    listen 80;
    server_name _;

    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;

    gzip on;
    gzip_types text/plain text/css application/json application/javascript text/xml;
    gzip_min_length 256;

    location = /api/health {
        access_log off;
        proxy_pass http://127.0.0.1:3000;
        proxy_http_version 1.1;
        proxy_set_header Connection "";
    }

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
    }

    location ~* \.(jpg|jpeg|png|gif|ico|css|js|woff2)$ {
        proxy_pass http://127.0.0.1:3000;
        expires 7d;
        add_header Cache-Control "public, immutable";
        access_log off;
    }
}
NGINXEOF

sudo rm -f /etc/nginx/sites-enabled/default
sudo ln -sf /etc/nginx/sites-available/cineverse /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl restart nginx
sudo systemctl enable nginx

# =====================================================
# VERIFY
# =====================================================
sleep 3
echo ""
echo "=========================================="
echo "  Setup Complete! (Production-Grade)"
echo "=========================================="
echo ""
echo "Service Status:"
sudo systemctl is-active cineverse && echo "  CineVerse: ✅ Running" || echo "  CineVerse: ❌ Not running"
sudo systemctl is-active nginx && echo "  Nginx:     ✅ Running" || echo "  Nginx:     ❌ Not running"
echo ""
echo "⚠️  IMPORTANT: Edit config.js and update DB_HOST"
echo ""
echo "   nano config.js"
echo "   Change: 'YOUR_DB_SERVER_PRIVATE_IP_OR_RDS_ENDPOINT'"
echo "   To:     'cineverse-db.xxxx.rds.amazonaws.com'"
echo ""
echo "   Then restart:"
echo "   sudo systemctl restart cineverse"
echo ""
echo "Access: http://<this-server-public-ip>"
echo ""
echo "  Internet → :80 (Nginx) → :3000 (Node.js/systemd)"
echo ""
echo "  ✅ systemd  - auto-start on boot (AMI safe)"
echo "  ✅ systemd  - auto-restart on crash (5s delay)"
echo "  ✅ Nginx    - reverse proxy on port 80"
echo ""
echo "Useful commands:"
echo "  sudo systemctl status cineverse     - check status"
echo "  sudo journalctl -u cineverse -f     - live logs"
echo "  sudo systemctl restart cineverse    - restart app"
echo "  tail -f /var/log/cineverse/app.log  - app logs"
echo ""