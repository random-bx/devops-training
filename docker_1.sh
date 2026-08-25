#!/bin/bash

REGION="ap-southeast-2"
KEY="ver"

echo ""
echo "------ Finding Default VPC ------"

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

SG_ID=$(aws ec2 describe-security-groups \
    --region "$REGION" \
    --query "SecurityGroups[?VpcId=='$VPC_ID' && GroupName=='default'].GroupId | [0]" \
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
docker pull hello-world
docker run hello-world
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
echo "------ Waiting for Docker Setup ------"

sleep 30

echo ""
echo "------ Running Q1 ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker pull hello-world && sudo docker run hello-world"