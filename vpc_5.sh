#!/bin/bash

source vars.env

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

cat >> vars.env <<EOF
PUBLIC_RT_ID=$PUBLIC_RT_ID
EOF

echo ""
echo "------ ROUTE TABLE ------"

aws ec2 describe-route-tables \
    --region "$REGION" \
    --route-table-ids "$PUBLIC_RT_ID" \
    --query 'RouteTables[0].{RouteTableID:RouteTableId,Destination:Routes[?GatewayId==`'$IGW_ID'`].DestinationCidrBlock|[0]}' \
    --output table
