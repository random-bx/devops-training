#!/bin/bash

REGION="ap-southeast-2"
INSTANCE_ID="i-056af3df9661a7c8b"
KEY="ver"

echo ""
echo "------ Getting EC2 Public IP ------"

PUBLIC_IP=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

echo "Public IP: $PUBLIC_IP"

echo ""
echo "------ Copying provisioner.sh ------"

scp -i "$KEY.pem" \
    provisioner.sh \
    ubuntu@"$PUBLIC_IP":~/provisioner.sh

echo ""
echo "------ Executing provisioner.sh ------"

ssh -i "$KEY.pem" ubuntu@"$PUBLIC_IP" \
    "chmod +x ~/provisioner.sh && ~/provisioner.sh"


