#!/bin/bash

source vars.env

echo ""
echo "------ Allocating Elastic IP ------"

ALLOCATION_ID=$(aws ec2 allocate-address \
    --region "$REGION" \
    --domain vpc \
    --query 'AllocationId' \
    --output text)

echo "Allocation ID: $ALLOCATION_ID"

echo ""
echo "------ Creating NAT Gateway ------"

NAT_GW_ID=$(aws ec2 create-nat-gateway \
    --region "$REGION" \
    --subnet-id "$PUBLIC_SUBNET_ID" \
    --allocation-id "$ALLOCATION_ID" \
    --query 'NatGateway.NatGatewayId' \
    --output text)

echo "NAT Gateway: $NAT_GW_ID"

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

cat >> vars.env <<EOF
ALLOCATION_ID=$ALLOCATION_ID
NAT_GW_ID=$NAT_GW_ID
PRIVATE_RT_ID=$PRIVATE_RT_ID
EOF

echo ""
echo "------ NAT SETUP COMPLETE ------"
echo "NAT Gateway: $NAT_GW_ID"
echo "Private RT  : $PRIVATE_RT_ID"
echo "--------------------------------"
