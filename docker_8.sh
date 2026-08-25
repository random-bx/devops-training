#!/bin/bash

REGION="ap-southeast-2"
INSTANCE_ID="i-056af3df9661a7c8b"
KEY="ver"

DOCKER_USER="biswajitdas17"
IMAGE_NAME="devflow"
TAG="latest"

APP_DIR="$HOME/DEVOPS/app1"

echo ""
echo "------ Checking Application ------"

if [ ! -f "$APP_DIR/Dockerfile" ]; then
    echo "Dockerfile not found: $APP_DIR/Dockerfile"
    exit 1
fi

echo "Application found."

echo ""
echo "------ Getting EC2 Public IP ------"

PUBLIC_IP=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

if [ "$PUBLIC_IP" = "None" ] || [ -z "$PUBLIC_IP" ]; then
    echo "EC2 instance has no public IP."
    exit 1
fi

echo "Public IP: $PUBLIC_IP"

echo ""
echo "------ Installing Docker ------"

ssh -i "$KEY.pem" ubuntu@"$PUBLIC_IP" \
    "sudo apt update -qq && \
     sudo apt install docker.io -y -qq && \
     sudo systemctl enable --now docker"

echo ""
echo "------ Copying Application ------"

ssh -i "$KEY.pem" ubuntu@"$PUBLIC_IP" \
    "rm -rf ~/app1 && mkdir -p ~/app1"

scp -i "$KEY.pem" -r "$APP_DIR"/. \
    ubuntu@"$PUBLIC_IP":~/app1/

echo ""
echo "------ Building Docker Image ------"

ssh -i "$KEY.pem" ubuntu@"$PUBLIC_IP" \
    "cd ~/app1 && \
     sudo docker build -t $DOCKER_USER/$IMAGE_NAME:$TAG ."

if [ $? -ne 0 ]; then
    echo "Docker image build failed."
    exit 1
fi

echo ""
echo "------ Docker Hub Login ------"

read -s -p "Enter Docker Hub Access Token: " DOCKER_TOKEN
echo ""

echo "$DOCKER_TOKEN" | ssh -i "$KEY.pem" ubuntu@"$PUBLIC_IP" \
    "sudo docker login \
     -u '$DOCKER_USER' \
     --password-stdin"

if [ $? -ne 0 ]; then
    echo "Docker Hub login failed."
    exit 1
fi

echo "Docker Hub login successful."

echo ""
echo "------ Uploading Image ------"

ssh -i "$KEY.pem" ubuntu@"$PUBLIC_IP" \
    "sudo docker push $DOCKER_USER/$IMAGE_NAME:$TAG"

if [ $? -ne 0 ]; then
    echo "Docker image push failed."
    exit 1
fi

echo ""
echo "Docker Hub Image:"
echo "$DOCKER_USER/$IMAGE_NAME:$TAG"

echo ""
echo "docker pull $DOCKER_USER/$IMAGE_NAME:$TAG"
echo "docker run -d -p 8080:8080 $DOCKER_USER/$IMAGE_NAME:$TAG"
