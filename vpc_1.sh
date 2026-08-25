#!/bin/bash

REGION="ap-southeast-2"
VPC_CIDR="10.0.0.0/16"
PUBLIC_CIDR="10.0.1.0/24"
PRIVATE_CIDR="10.0.2.0/24"

echo ""
echo "------ Creating VPC ------"

VPC_ID=$(aws ec2 create-vpc \
    --region "$REGION" \
    --cidr-block "$VPC_CIDR" \
    --query 'Vpc.VpcId' \
    --output text)

aws ec2 create-tags \
    --region "$REGION" \
    --resources "$VPC_ID" \
    --tags Key=Name,Value=assignment-vpc

echo "VPC ID: $VPC_ID"

echo ""
echo "------ Creating Subnets ------"

AZ=$(aws ec2 describe-availability-zones \
    --region "$REGION" \
    --query 'AvailabilityZones[0].ZoneName' \
    --output text)

PUBLIC_SUBNET_ID=$(aws ec2 create-subnet \
    --region "$REGION" \
    --vpc-id "$VPC_ID" \
    --cidr-block "$PUBLIC_CIDR" \
    --availability-zone "$AZ" \
    --query 'Subnet.SubnetId' \
    --output text)

PRIVATE_SUBNET_ID=$(aws ec2 create-subnet \
    --region "$REGION" \
    --vpc-id "$VPC_ID" \
    --cidr-block "$PRIVATE_CIDR" \
    --availability-zone "$AZ" \
    --query 'Subnet.SubnetId' \
    --output text)

echo "Public Subnet : $PUBLIC_SUBNET_ID"
echo "Private Subnet: $PRIVATE_SUBNET_ID"

echo ""
echo "------ Creating Internet Gateway ------"

IGW_ID=$(aws ec2 create-internet-gateway \
    --region "$REGION" \
    --query 'InternetGateway.InternetGatewayId' \
    --output text)

aws ec2 attach-internet-gateway \
    --region "$REGION" \
    --vpc-id "$VPC_ID" \
    --internet-gateway-id "$IGW_ID"

echo "IGW: $IGW_ID"

echo ""
echo "------ Creating Public Route Table ------"

PUBLIC_RT_ID=$(aws ec2 create-route-table \
    --region "$REGION" \
    --vpc-id "$VPC_ID" \
    --query 'RouteTable.RouteTableId' \
    --output text)

aws ec2 create-route \
    --region "$REGION" \
    --route-table-id "$PUBLIC_RT_ID" \
    --destination-cidr-block 0.0.0.0/0 \
    --gateway-id "$IGW_ID"

aws ec2 associate-route-table \
    --region "$REGION" \
    --route-table-id "$PUBLIC_RT_ID" \
    --subnet-id "$PUBLIC_SUBNET_ID"

echo "Public Route Table: $PUBLIC_RT_ID"

echo ""
echo "------ Creating Elastic IP ------"

ALLOCATION_ID=$(aws ec2 allocate-address \
    --region "$REGION" \
    --domain vpc \
    --query 'AllocationId' \
    --output text)

echo "EIP Allocation: $ALLOCATION_ID"

echo ""
echo "------ Creating NAT Gateway ------"

NAT_GW_ID=$(aws ec2 create-nat-gateway \
    --region "$REGION" \
    --subnet-id "$PUBLIC_SUBNET_ID" \
    --allocation-id "$ALLOCATION_ID" \
    --query 'NatGateway.NatGatewayId' \
    --output text)

echo "NAT Gateway: $NAT_GW_ID"

echo ""
echo "------ Waiting for NAT Gateway ------"

aws ec2 wait nat-gateway-available \
    --region "$REGION" \
    --nat-gateway-ids "$NAT_GW_ID"

echo ""
echo "------ Creating Private Route Table ------"

PRIVATE_RT_ID=$(aws ec2 create-route-table \
    --region "$REGION" \
    --vpc-id "$VPC_ID" \
    --query 'RouteTable.RouteTableId' \
    --output text)

aws ec2 create-route \
    --region "$REGION" \
    --route-table-id "$PRIVATE_RT_ID" \
    --destination-cidr-block 0.0.0.0/0 \
    --nat-gateway-id "$NAT_GW_ID"

aws ec2 associate-route-table \
    --region "$REGION" \
    --route-table-id "$PRIVATE_RT_ID" \
    --subnet-id "$PRIVATE_SUBNET_ID"

echo ""
echo "------ VPC SUMMARY ------"
echo "VPC ID        : $VPC_ID"
echo "Public Subnet : $PUBLIC_SUBNET_ID"
echo "Private Subnet: $PRIVATE_SUBNET_ID"
echo "IGW           : $IGW_ID"
echo "Public RT     : $PUBLIC_RT_ID"
echo "NAT Gateway   : $NAT_GW_ID"
echo "Private RT    : $PRIVATE_RT_ID"
echo "-------------------------"
