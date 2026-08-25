#!/bin/bash

source vars.env

KEY="ver"

echo ""
echo "------ Creating Second Subnet ------"

SUBNET_2=$(aws ec2 describe-subnets \
    --region "$REGION" \
    --filters \
        "Name=vpc-id,Values=$VPC_ID" \
        "Name=cidr-block,Values=10.0.3.0/24" \
    --query 'Subnets[0].SubnetId' \
    --output text)

if [ "$SUBNET_2" = "None" ]; then
    SUBNET_2=$(aws ec2 create-subnet \
        --region "$REGION" \
        --vpc-id "$VPC_ID" \
        --cidr-block 10.0.3.0/24 \
        --availability-zone "$AZ" \
        --query 'Subnet.SubnetId' \
        --output text)

    echo "Second Subnet: $SUBNET_2"
else
    echo "Second Subnet already exists: $SUBNET_2"
fi

aws ec2 modify-subnet-attribute \
    --region "$REGION" \
    --subnet-id "$SUBNET_2" \
    --map-public-ip-on-launch

aws ec2 associate-route-table \
    --region "$REGION" \
    --route-table-id "$PUBLIC_RT_ID" \
    --subnet-id "$SUBNET_2" >/dev/null 2>&1

echo ""
echo "------ Creating Communication Security Group ------"

SG_COMM=$(aws ec2 create-security-group \
    --region "$REGION" \
    --group-name vpc-communication-sg \
    --description "SSH and Ping between VPC instances" \
    --vpc-id "$VPC_ID" \
    --query 'GroupId' \
    --output text)

echo "Security Group: $SG_COMM"

aws ec2 authorize-security-group-ingress \
    --region "$REGION" \
    --group-id "$SG_COMM" \
    --protocol tcp \
    --port 22 \
    --source-group "$SG_COMM" >/dev/null

aws ec2 authorize-security-group-ingress \
    --region "$REGION" \
    --group-id "$SG_COMM" \
    --protocol icmp \
    --port -1 \
    --source-group "$SG_COMM" >/dev/null

echo ""
echo "------ Finding Ubuntu AMI ------"

AMI=$(aws ec2 describe-images \
    --region "$REGION" \
    --owners 099720109477 \
    --filters \
        "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*" \
        "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --output text)

echo "AMI: $AMI"

echo ""
echo "------ Creating Instance 1 ------"

INSTANCE_1=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$PUBLIC_SUBNET_ID" \
    --security-group-ids "$SG_COMM" \
    --key-name "$KEY" \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Instance 1: $INSTANCE_1"

echo ""
echo "------ Creating Instance 2 ------"

INSTANCE_2=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET_2" \
    --security-group-ids "$SG_COMM" \
    --key-name "$KEY" \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Instance 2: $INSTANCE_2"

echo ""
echo "------ Waiting for Instances ------"

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$INSTANCE_1" "$INSTANCE_2"

PRIVATE_IP_1=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_1" \
    --query 'Reservations[0].Instances[0].PrivateIpAddress' \
    --output text)

PRIVATE_IP_2=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_2" \
    --query 'Reservations[0].Instances[0].PrivateIpAddress' \
    --output text)

PUBLIC_IP_1=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_1" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

PUBLIC_IP_2=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_2" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

echo ""
echo "------ INSTANCE SUMMARY ------"
echo "Instance 1 ID      : $INSTANCE_1"
echo "Instance 1 Private : $PRIVATE_IP_1"
echo "Instance 1 Public  : $PUBLIC_IP_1"
echo ""
echo "Instance 2 ID      : $INSTANCE_2"
echo "Instance 2 Private : $PRIVATE_IP_2"
echo "Instance 2 Public  : $PUBLIC_IP_2"
echo "------------------------------"

echo ""
echo "------ Setting Up SSH Agent ------"

eval "$(ssh-agent -s)" >/dev/null
ssh-add ver.pem >/dev/null

echo "SSH key added."

echo ""
echo "------ PING TEST ------"

ssh -A -i ver.pem ubuntu@$PUBLIC_IP_1 \
    "ping -c 4 $PRIVATE_IP_2"

echo ""
echo "------ SSH TEST ------"

ssh -A -i ver.pem ubuntu@$PUBLIC_IP_1 \
    "ssh ubuntu@$PRIVATE_IP_2 'echo SSH communication successful'"
