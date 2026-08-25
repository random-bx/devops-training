#!/bin/bash

REGION="ap-southeast-2"
SUBNET="subnet-0d47beeed29b24977"
SG="sg-0cf9aa533ef831131"
KEY="ver"

echo ""
echo "------ Finding Latest Ubuntu 24.04 LTS AMI ------"

AMI=$(aws ec2 describe-images \
    --region "$REGION" \
    --owners 099720109477 \
    --filters \
        "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*" \
        "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --output text)

echo "AMI ID: $AMI"

BACKEND_DATA=$(cat <<'EOF'
#!/bin/bash

PRIVATE_IP=$(hostname -I | awk '{print $1}')

apt update -qq
apt install nginx -y -qq >/dev/null 2>&1

cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html>
<head>
    <title>Backend Server</title>
</head>
<body>
    <h1>Backend Web Server</h1>
    <h2>Private IP: $PRIVATE_IP</h2>
</body>
</html>
HTML

systemctl enable nginx
systemctl restart nginx
EOF
)

echo ""
echo "------ Creating Backend Server 1 ------"

BACKEND1=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET" \
    --security-group-ids "$SG" \
    --key-name "$KEY" \
    --user-data "$BACKEND_DATA" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=backend-1}]' \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Backend 1 ID: $BACKEND1"

echo ""
echo "------ Creating Backend Server 2 ------"

BACKEND2=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET" \
    --security-group-ids "$SG" \
    --key-name "$KEY" \
    --user-data "$BACKEND_DATA" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=backend-2}]' \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Backend 2 ID: $BACKEND2"

echo ""
echo "------ Waiting for Backend Servers ------"

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$BACKEND1" "$BACKEND2"

BACKEND_IP1=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$BACKEND1" \
    --query 'Reservations[0].Instances[0].PrivateIpAddress' \
    --output text)

BACKEND_IP2=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$BACKEND2" \
    --query 'Reservations[0].Instances[0].PrivateIpAddress' \
    --output text)

echo "Backend 1 Private IP: $BACKEND_IP1"
echo "Backend 2 Private IP: $BACKEND_IP2"

PROXY_DATA=$(cat <<EOF
#!/bin/bash

apt update -qq
apt install nginx -y -qq >/dev/null 2>&1

cat > /etc/nginx/sites-available/default <<NGINX
upstream backend {
    server $BACKEND_IP1;
    server $BACKEND_IP2;
}

server {
    listen 80;

    location / {
        proxy_pass http://backend;
    }
}
NGINX

systemctl enable nginx
systemctl restart nginx
EOF
)

echo ""
echo "------ Creating Reverse Proxy ------"

PROXY=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET" \
    --security-group-ids "$SG" \
    --key-name "$KEY" \
    --user-data "$PROXY_DATA" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=reverse-proxy}]' \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Reverse Proxy ID: $PROXY"

echo ""
echo "------ Waiting for Reverse Proxy ------"

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$PROXY"

PROXY_IP=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$PROXY" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

echo ""
echo "------ REVERSE PROXY SUMMARY ------"
echo "Proxy ID    : $PROXY"
echo "Proxy IP    : $PROXY_IP"
echo "Backend 1   : $BACKEND_IP1"
echo "Backend 2   : $BACKEND_IP2"
echo "-----------------------------------"
echo ""
echo "Open: http://$PROXY_IP"
