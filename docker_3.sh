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

echo ""
echo "------ Installing Docker ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo apt update -qq && sudo apt install docker.io -y -qq && sudo systemctl enable --now docker"

echo ""
echo "------ Pulling MySQL Image ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker pull mysql:8.0"

echo ""
echo "------ Running MySQL Container ------"

ssh -t -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker run --rm -it -e MYSQL_ROOT_PASSWORD=root123 mysql:8.0 bash"
