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

echo ""
echo "------ Creating EC2 Instance ------"

INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET" \
    --security-group-ids "$SG" \
    --key-name "$KEY" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=nginx-server}]' \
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
echo "------ Waiting for SSH ------"

sleep 10

echo ""
echo "------ Copying ec2_script.sh ------"

scp -i ver.pem ec2_script.sh ubuntu@"$PUBLIC_IP":/home/ubuntu/

echo ""
echo "------ Executing ec2_script.sh ------"

ssh -i ver.pem ubuntu@"$PUBLIC_IP" \
    "chmod +x ec2_script.sh && ./ec2_script.sh"

echo ""
echo "------ NGINX SERVER READY ------"
echo "Instance ID : $INSTANCE_ID"
echo "Public IP   : $PUBLIC_IP"
echo "--------------------------------"
