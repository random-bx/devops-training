#!/bin/bash
nginx -v
if [[ "$?" -ne 0 ]]; then
sudo apt install nginx -y
fi
sudo systemctl start nginx
ls -l /var/www/html/
sudo cp /var/www/html/index.nginx-debian.html /var/www/html/index.nginx-debian.html.bak
sudo tee /var/www/html/index.nginx-debian.html > /dev/null <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>My Nginx Server</title>
</head>
<body>
    <h1>Welcome to Nginx</h1>
    <p>Nginx server is running successfully.</p>
</body>
</html>
EOF

sudo systemctl reload nginx
echo "------CPU & Running Process------"
top -bn1 | head -15
echo "------Memory Usage------"
free -h
echo "------Disk Usage------"
df -h
sudo systemctl status nginx

