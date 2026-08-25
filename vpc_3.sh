#!/bin/bash

source vars.env

AZ=$(aws ec2 describe-availability-zones \
    --region "$REGION" \
    --query 'AvailabilityZones[0].ZoneName' \
    --output text)

echo ""
echo "------ Creating Public Subnet ------"

PUBLIC_SUBNET_ID=$(aws ec2 create-subnet \
    --region "$REGION" \
    --vpc-id "$VPC_ID" \
    --cidr-block 10.0.1.0/24 \
    --availability-zone "$AZ" \
    --query 'Subnet.SubnetId' \
    --output text)

echo "Public Subnet: $PUBLIC_SUBNET_ID"

echo ""
echo "------ Creating Private Subnet ------"

PRIVATE_SUBNET_ID=$(aws ec2 create-subnet \
    --region "$REGION" \
    --vpc-id "$VPC_ID" \
    --cidr-block 10.0.2.0/24 \
    --availability-zone "$AZ" \
    --query 'Subnet.SubnetId' \
    --output text)

echo "Private Subnet: $PRIVATE_SUBNET_ID"

cat >> vars.env <<EOF
PUBLIC_SUBNET_ID=$PUBLIC_SUBNET_ID
PRIVATE_SUBNET_ID=$PRIVATE_SUBNET_ID
AZ=$AZ
EOF

echo ""
echo "Subnet IDs saved to vars.env."
