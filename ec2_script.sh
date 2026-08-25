#!/bin/bash

PRIVATE_IP=$(hostname -I | awk '{print $1}')

echo ""
echo "------ Installing Nginx ------"

sudo apt update -qq && sudo apt install nginx -y -qq >/dev/null 2>&1

echo ""
echo "Nginx installed successfully."

echo ""
echo "------ Updating Web Page ------"

sudo tee /var/www/html/index.html > /dev/null <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Ubuntu Nginx Server</title>
</head>
<body>
    <h1>Nginx Web Server</h1>
    <h2>Private IP: $PRIVATE_IP</h2>
</body>
</html>
EOF

sudo systemctl enable nginx
sudo systemctl restart nginx

echo ""
echo "------ NGINX SERVER ------"
echo "Nginx Status : Running"
echo "Private IP   : $PRIVATE_IP"
echo "--------------------------"
