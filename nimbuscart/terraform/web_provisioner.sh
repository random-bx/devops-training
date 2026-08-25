#!/bin/bash

#---- Docker ----

apt update -qq
apt install -y docker.io -qq

systemctl enable docker
systemctl start docker

#---- Frontend ----

# Terraform uploads the static files to the ubuntu user's home directory.
# Nginx mounts this root-owned directory, so copy them before the container starts.
mkdir -p /opt/nimbuscart/frontend
cp -a /home/ubuntu/frontend/. /opt/nimbuscart/frontend/
chmod -R a+rX /opt/nimbuscart/frontend

#---- Nginx Config ----

cat > /opt/nimbuscart/nginx.conf <<EOF
server {
    listen 80;
    server_name _;

    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    location /api/ {
        proxy_pass http://${APP_PRIVATE_IP}:8080/;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF

#---- Nginx ----

docker pull nginx:1.27-alpine

docker rm -f nimbuscart-web 2>/dev/null || true

docker run -d \
  --name nimbuscart-web \
  --restart unless-stopped \
  -p 80:80 \
  -v /opt/nimbuscart/frontend:/usr/share/nginx/html:ro \
  -v /opt/nimbuscart/nginx.conf:/etc/nginx/conf.d/default.conf:ro \
  nginx:1.27-alpine

echo "Nginx started."
