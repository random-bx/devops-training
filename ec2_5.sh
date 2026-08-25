#!/bin/bash

REGION="ap-southeast-2"
SUBNET="subnet-0d47beeed29b24977"
KEY="franz"
SG_NAME="franz-sg"

echo ""
echo "Creating key pair..."

aws ec2 create-key-pair \
    --region "$REGION" \
    --key-name "$KEY" \
    --query 'KeyMaterial' \
    --output text > franz.pem

chmod 400 franz.pem

echo "Key pair created: franz"

echo ""
echo "Creating security group..."

VPC_ID=$(aws ec2 describe-subnets \
    --region "$REGION" \
    --subnet-ids "$SUBNET" \
    --query 'Subnets[0].VpcId' \
    --output text)

SG_ID=$(aws ec2 create-security-group \
    --region "$REGION" \
    --group-name "$SG_NAME" \
    --description "Security group for Q5" \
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

echo ""
echo "Finding Ubuntu AMI..."

AMI=$(aws ec2 describe-images \
    --region "$REGION" \
    --owners 099720109477 \
    --filters \
        "Name=name,Values=ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*" \
        "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --output text)

echo ""
echo "Creating EC2 instance..."

INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET" \
    --security-group-ids "$SG_ID" \
    --key-name "$KEY" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=franz-instance}]' \
    --query 'Instances[0].InstanceId' \
    --output text)

echo ""
echo "------ EC2 INSTANCE SUMMARY ------"
echo "Instance ID   : $INSTANCE_ID"
echo "Key Pair      : $KEY"
echo "Security Group: $SG_ID"
echo "Instance Type : t3.micro"
echo "----------------------------------"
