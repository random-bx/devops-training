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
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=ubuntu-lts}]' \
    --query 'Instances[0].InstanceId' \
    --output text)

echo ""
echo "------ INSTANCE SUMMARY ------"
echo "Instance ID   : $INSTANCE_ID"
echo "AMI ID        : $AMI"
echo "Instance Type : t3.micro"
echo "------------------------------"
