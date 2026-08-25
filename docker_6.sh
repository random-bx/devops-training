#!/bin/bash

REGION="ap-southeast-2"
KEY="ver"

# Existing security group
SG_ID="sg-0ee99fadeefe0052e"

# Docker Hub
DOCKER_USER="biswajitdas17"
IMAGE_NAME="getting-started"
TAG="latest"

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

if [ -z "$INSTANCE_ID" ] || [ "$INSTANCE_ID" = "None" ]; then
    echo "Failed to create instance."
    exit 1
fi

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
echo "------ Installing Docker ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo apt update -qq && \
     sudo apt install docker.io -y -qq && \
     sudo systemctl enable --now docker"

echo ""
echo "------ Pulling Getting Started Image ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker pull docker/getting-started"

echo ""
echo "------ Running Getting Started App ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker run -d \
     --name getting-started \
     -p 80:80 \
     docker/getting-started"

echo ""
echo "Getting Started App:"
echo "http://$PUBLIC_IP"

echo ""
echo "------ Creating Our Container Image ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker commit \
     getting-started \
     $DOCKER_USER/$IMAGE_NAME:$TAG"

echo ""
echo "Image created:"
echo "$DOCKER_USER/$IMAGE_NAME:$TAG"

echo ""
echo "------ Docker Hub Login ------"

read -s -p "Enter Docker Hub Access Token: " DOCKER_TOKEN
echo ""

echo "$DOCKER_TOKEN" | ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker login \
     -u '$DOCKER_USER' \
     --password-stdin"

if [ $? -ne 0 ]; then
    echo "Docker Hub login failed."
    exit 1
fi

echo "Docker Hub login successful."

echo ""
echo "------ Uploading Image to Docker Hub ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker push \
     $DOCKER_USER/$IMAGE_NAME:$TAG"

if [ $? -ne 0 ]; then
    echo "Docker image push failed."
    exit 1
fi

echo ""
echo "------ IMAGE UPLOADED SUCCESSFULLY ------"

echo ""
echo "Docker Hub Image:"
echo "$DOCKER_USER/$IMAGE_NAME:$TAG"