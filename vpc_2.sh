#!/bin/bash

REGION="ap-southeast-2"
VPC_CIDR="10.0.0.0/16"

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

cat > vars.env <<EOF
REGION=$REGION
VPC_ID=$VPC_ID
EOF

echo ""
echo "------ Verifying VPC ------"

aws ec2 describe-vpcs \
    --region "$REGION" \
    --vpc-ids "$VPC_ID" \
    --query 'Vpcs[0].{ID:VpcId,CIDR:CidrBlock,State:State}' \
    --output table

echo ""
echo "VPC ID saved to vars.env"
