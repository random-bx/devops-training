#!/bin/bash

REGION="ap-southeast-2"
SUBNET="subnet-0d47beeed29b24977"
KEY="ver"
SG_NAME="q8-ssh-sg"

echo "Creating security group..."

VPC_ID=$(aws ec2 describe-subnets \
    --region "$REGION" \
    --subnet-ids "$SUBNET" \
    --query 'Subnets[0].VpcId' \
    --output text)

SG_ID=$(aws ec2 create-security-group \
    --region "$REGION" \
    --group-name "$SG_NAME" \
    --description "Allow SSH from anywhere" \
    --vpc-id "$VPC_ID" \
    --query 'GroupId' \
    --output text)

aws ec2 authorize-security-group-ingress \
    --region "$REGION" \
    --group-id "$SG_ID" \
    --protocol tcp \
    --port 22 \
    --cidr 0.0.0.0/0

echo "Security Group: $SG_ID"

echo "Finding latest Ubuntu AMI..."

AMI=$(aws ec2 describe-images \
    --region "$REGION" \
    --owners 099720109477 \
    --filters \
        "Name=name,Values=ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*" \
        "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --output text)

echo "Creating EC2 instance..."

INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET" \
    --security-group-ids "$SG_ID" \
    --key-name "$KEY" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=q8-instance}]' \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Instance ID: $INSTANCE_ID"

echo "Waiting for instance..."

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID"

echo ""
echo "------ EC2 INSTANCE TABLE ------"

aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].{InstanceID:InstanceId,InstanceName:Tags[?Key==`Name`]|[0].Value,PublicDNS:PublicDnsName}' \
    --output table

echo "---------------------------------"