#!/bin/bash

REGION="ap-southeast-2"
SUBNET="subnet-0d47beeed29b24977"
SG="sg-0cf9aa533ef831131"
KEY="ver"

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
    --security-group-ids "$SG" \
    --key-name "$KEY" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=ec2-1}]' \
    --query 'Instances[0].InstanceId' \
    --output text)

if [ $? -eq 0 ] && [ -n "$INSTANCE_ID" ]; then
    echo ""
    echo "------ EC2 INSTANCE CREATED SUCCESSFULLY ------"
    echo "Instance ID    : $INSTANCE_ID"
    echo "Instance Type  : t3.micro"
    echo "Security Group : $SG"
    echo "Key Pair       : $KEY"
    echo "Region         : $REGION"
    echo "-----------------------------------------------"
else
    echo ""
    echo "ERROR: Failed to create EC2 instance."
    exit 1
fi
