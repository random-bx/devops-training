#!/bin/bash

echo "------ Installing Nginx ------"

apt update -y > /dev/null 2>&1
apt install -y nginx > /dev/null 2>&1

echo "------ Starting Nginx ------"

systemctl start nginx
systemctl enable nginx

echo "------ Creating Web Page ------"

cat > /var/www/html/index.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Terraform Nginx Server</title>
</head>
<body>
    <h1>Welcome to Nginx Web Server</h1>
    <p>This server was created using Terraform.</p>
</body>
</html>
EOF

echo "------ Nginx Setup Completed ------"