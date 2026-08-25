#!/bin/bash

REGION="ap-southeast-2"
SUBNET="subnet-0d47beeed29b24977"
SG="sg-0cf9aa533ef831131"
KEY="ver"
USER="pot"

echo ""
echo "------ Creating IAM User ------"

aws iam create-user \
    --user-name "$USER" 2>/dev/null

aws iam attach-user-policy \
    --user-name "$USER" \
    --policy-arn arn:aws:iam::aws:policy/AdministratorAccess

aws iam attach-user-policy \
    --user-name "$USER" \
    --policy-arn arn:aws:iam::aws:policy/AmazonEC2FullAccess

echo "IAM User: $USER"

echo ""
echo "------ Finding Latest Ubuntu AMI ------"

AMI=$(aws ec2 describe-images \
    --region "$REGION" \
    --owners 099720109477 \
    --filters \
        "Name=name,Values=ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*" \
        "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --output text)

echo "AMI: $AMI"

for i in 1 2 3 4 5
do
    echo ""
    echo "------ Creating pod-$i ------"

    INSTANCE_ID=$(aws ec2 run-instances \
        --region "$REGION" \
        --image-id "$AMI" \
        --instance-type t3.micro \
        --subnet-id "$SUBNET" \
        --security-group-ids "$SG" \
        --key-name "$KEY" \
        --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=pod-$i}]" \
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
    echo "Installing Nginx..."

    if ssh -i ver.pem ubuntu@"$PUBLIC_IP" \
        "sudo apt update -qq && sudo apt install nginx -y -qq" >/dev/null 2>&1
    then
        echo "Nginx installed successfully."
        echo "Public IP: $PUBLIC_IP"
    else
        echo "Nginx installation failed."
    fi

done

echo ""
echo "------ ALL INSTANCES COMPLETED ------"
