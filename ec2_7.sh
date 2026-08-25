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
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Instance ID: $INSTANCE_ID"

echo "Waiting for instance..."

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID"

EIP=$(aws ec2 describe-addresses \
    --region "$REGION" \
    --filters "Name=instance-id,Values=$INSTANCE_ID" \
    --query 'Addresses[0].PublicIp' \
    --output text)


if [ "$EIP" = "None" ] || [ -z "$EIP" ]; then
    echo "------ ELASTIC IP CHECK ------"
    echo "Instance ID : $INSTANCE_ID"
    echo "Elastic IP  : Not Assigned"
    echo "------------------------------"
else
    echo "------ ELASTIC IP CHECK ------"
    echo "Instance ID : $INSTANCE_ID"
    echo "Elastic IP  : $EIP"
    echo "------------------------------"
fi