#!/usr/bin/env bash
# Quick deploy on Ubuntu 22.04+ (GCE e2-micro). Run as your normal user (e.g., ubuntu).
set -euo pipefail

APP_DIR="$HOME/streamlit-2apps"

sudo apt-get update -y
sudo apt-get install -y python3-venv python3-pip nginx

# Clone repo if not already present
if [ ! -d "$APP_DIR" ]; then
  git clone https://github.com/your-username/streamlit-2apps.git "$APP_DIR" || true
fi

cd "$APP_DIR"

# Python venv
python3 -m venv .venv
. .venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt

# Systemd services
sudo tee /etc/systemd/system/streamlit-app1.service >/dev/null <<'UNIT'
[Unit]
Description=Streamlit App 1 (port 8501)
After=network.target

[Service]
Type=simple
WorkingDirectory=/home/ubuntu/streamlit-2apps
Environment=PYTHONUNBUFFERED=1
ExecStart=/home/ubuntu/streamlit-2apps/.venv/bin/streamlit run /home/ubuntu/streamlit-2apps/app1.py --server.address=127.0.0.1 --server.port=8501 --server.baseUrlPath=/app1 --server.fileWatcherType=none
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT

sudo tee /etc/systemd/system/streamlit-app2.service >/dev/null <<'UNIT'
[Unit]
Description=Streamlit App 2 (port 8502)
After=network.target

[Service]
Type=simple
WorkingDirectory=/home/ubuntu/streamlit-2apps
Environment=PYTHONUNBUFFERED=1
ExecStart=/home/ubuntu/streamlit-2apps/.venv/bin/streamlit run /home/ubuntu/streamlit-2apps/app2.py --server.address=127.0.0.1 --server.port=8502 --server.baseUrlPath=/app2 --server.fileWatcherType=none
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT

sudo systemctl daemon-reload
sudo systemctl enable --now streamlit-app1.service
sudo systemctl enable --now streamlit-app2.service

# Nginx site
sudo tee /etc/nginx/sites-available/streamlit-two.conf >/dev/null <<'NGINX'
# /etc/nginx/sites-available/streamlit-two.conf
# Enable with: sudo ln -s /etc/nginx/sites-available/streamlit-two.conf /etc/nginx/sites-enabled/streamlit-two.conf
# Then: sudo nginx -t && sudo systemctl reload nginx

server {
    listen 80;
    server_name _;  # replace with your domain if you add one

    # Optional: send / -> /app1/
    location = / {
        return 302 /app1/;
    }

    # App 1 (proxied to localhost:8501)
    location /app1/ {
        proxy_pass http://127.0.0.1:8501/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 86400;
    }

    # App 2 (proxied to localhost:8502)
    location /app2/ {
        proxy_pass http://127.0.0.1:8502/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 86400;
    }

    # (Optional) Serve static files more efficiently if needed
    location /static/ {
        alias /var/www/static/;
    }
}
NGINX

# Enable site and disable default
sudo rm -f /etc/nginx/sites-enabled/default
sudo ln -sf /etc/nginx/sites-available/streamlit-two.conf /etc/nginx/sites-enabled/streamlit-two.conf

# Test & reload Nginx
sudo nginx -t
sudo systemctl reload nginx

echo "Done. Visit: http://YOUR_EXTERNAL_IP/app1/ and /app2/"