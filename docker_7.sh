#!/bin/bash

PUBLIC_IP=$(aws ec2 describe-instances \
    --region ap-southeast-2 \
    --instance-ids i-056af3df9661a7c8b \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

DOCKER_USER="biswajitdas17"

echo ""
echo "------ INSTANCE ------"
echo "Instance ID : i-056af3df9661a7c8b"
echo "Public IP   : $PUBLIC_IP"

echo ""
echo "------ Installing Docker ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo apt update -qq && \
     sudo apt install docker.io -y -qq && \
     sudo systemctl enable --now docker"

echo ""
echo "------ Pulling Nginx Image ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker pull nginx:latest"

echo ""
echo "------ Renaming Image ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker tag nginx:latest $DOCKER_USER/mynginx:latest"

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
echo "------ Uploading mynginx ------"

ssh -i ver.pem ubuntu@$PUBLIC_IP \
    "sudo docker push $DOCKER_USER/mynginx:latest"

if [ $? -ne 0 ]; then
    echo "Docker image push failed."
    exit 1
fi

echo ""
echo "------ Q7 COMPLETED ------"

echo "Docker Hub Image:"
echo "$DOCKER_USER/mynginx:latest"
