#!/bin/bash

REGION="ap-southeast-2"
KEY="ver"
SG_ID="sg-0ee99fadeefe0052e"

VPC_ID=$(aws ec2 describe-vpcs \
    --region "$REGION" \
    --filters "Name=is-default,Values=true" \
    --query 'Vpcs[0].VpcId' \
    --output text)

SUBNET_ID=$(aws ec2 describe-subnets \
    --region "$REGION" \
    --filters \
        "Name=vpc-id,Values=$VPC_ID" \
        "Name=default-for-az,Values=true" \
    --query 'Subnets[0].SubnetId' \
    --output text)

AMI=$(aws ec2 describe-images \
    --region "$REGION" \
    --owners 099720109477 \
    --filters \
        "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*" \
        "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --output text)

echo ""
echo "------ Creating EC2 Instance ------"

INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET_ID" \
    --security-group-ids "$SG_ID" \
    --associate-public-ip-address \
    --key-name "$KEY" \
    --user-data '#!/bin/bash
apt update -qq
apt install docker.io -y -qq
systemctl enable --now docker
docker pull nginx
docker run -d --name nginx -p 80:80 nginx
' \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Instance ID: $INSTANCE_ID"

echo ""
echo "------ Waiting for Instance ------"

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID"

PUBLIC_IP=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

echo "Public IP: $PUBLIC_IP"

echo ""
echo "------ Checking Nginx ------"

for i in {1..20}; do

    HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" \
        "http://$PUBLIC_IP")

    if [ "$HTTP_STATUS" = "200" ]; then
        echo ""
        echo "Nginx webpage is actively hosted."
        echo "HTTP Status : $HTTP_STATUS"
        echo "URL         : http://$PUBLIC_IP"
        break
    fi

    sleep 5
done

if [ "$HTTP_STATUS" != "200" ]; then
    echo ""
    echo "Nginx webpage is not reachable."
    echo "HTTP Status : $HTTP_STATUS"
fi

