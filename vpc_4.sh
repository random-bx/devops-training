#!/bin/bash

source vars.env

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

echo "IGW ID: $IGW_ID"

cat >> vars.env <<EOF
IGW_ID=$IGW_ID
EOF

echo ""
echo "IGW attached successfully."
