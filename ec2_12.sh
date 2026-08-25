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

USER_DATA=$(cat <<'EOF'
#!/bin/bash

PRIVATE_IP=$(hostname -I | awk '{print $1}')

apt update -qq
apt install nginx -y -qq >/dev/null 2>&1

cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html>
<head>
    <title>EC2 Web Server</title>
</head>
<body>
    <h1>Nginx Web Server</h1>
    <h2>Private IP: $PRIVATE_IP</h2>
</body>
</html>
HTML

systemctl enable nginx
systemctl restart nginx
EOF
)

for i in 1 2
do
    echo ""
    echo "------ Creating web-server-$i ------"

    INSTANCE_ID=$(aws ec2 run-instances \
        --region "$REGION" \
        --image-id "$AMI" \
        --instance-type t3.micro \
        --subnet-id "$SUBNET" \
        --security-group-ids "$SG" \
        --key-name "$KEY" \
        --user-data "$USER_DATA" \
        --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=web-server-$i}]" \
        --query 'Instances[0].InstanceId' \
        --output text)

    echo "Instance ID: $INSTANCE_ID"

    aws ec2 wait instance-running \
        --region "$REGION" \
        --instance-ids "$INSTANCE_ID"

    PUBLIC_IP=$(aws ec2 describe-instances \
        --region "$REGION" \
        --instance-ids "$INSTANCE_ID" \
        --query 'Reservations[0].Instances[0].PublicIpAddress' \
        --output text)

    echo "Public IP: $PUBLIC_IP"
done

echo ""
echo "------ WEB SERVER SUMMARY ------"

aws ec2 describe-instances \
    --region "$REGION" \
    --filters "Name=tag:Name,Values=web-server-1,web-server-2" \
    --query 'Reservations[].Instances[].{ID:InstanceId,Name:Tags[?Key==`Name`]|[0].Value,PublicIP:PublicIpAddress}' \
    --output table

echo "--------------------------------"
