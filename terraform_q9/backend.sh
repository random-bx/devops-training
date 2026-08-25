#!/bin/bash

echo "------ Installing Nginx ------"

apt update -y > /dev/null 2>&1
apt install -y nginx > /dev/null 2>&1

echo "------ Creating Backend Web Server ------"

cat > /var/www/html/index.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Backend Server</title>
</head>
<body>
    <h1>Hello from Backend Server</h1>
</body>
</html>
EOF

systemctl enable nginx
systemctl restart nginx

echo "------ Backend Server Ready ------"