#!/bin/bash

source vars.env

KEY="ver.pem"

echo ""
echo "------ Creating Private Security Group ------"

PRIVATE_SG_ID=$(aws ec2 create-security-group \
    --region "$REGION" \
    --group-name private-vpc-sg \
    --description "Private EC2 SSH access" \
    --vpc-id "$VPC_ID" \
    --query 'GroupId' \
    --output text)

aws ec2 authorize-security-group-ingress \
    --region "$REGION" \
    --group-id "$PRIVATE_SG_ID" \
    --protocol tcp \
    --port 22 \
    --source-group "$SG_ID" >/dev/null

echo "Security Group: $PRIVATE_SG_ID"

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
echo "------ Creating Private Instance ------"

PRIVATE_INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$PRIVATE_SUBNET_ID" \
    --security-group-ids "$PRIVATE_SG_ID" \
    --key-name ver \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Instance ID: $PRIVATE_INSTANCE_ID"

echo ""
echo "------ Waiting for Instance ------"

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$PRIVATE_INSTANCE_ID"

PRIVATE_IP=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$PRIVATE_INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].PrivateIpAddress' \
    --output text)

cat >> vars.env <<EOF
PRIVATE_SG_ID=$PRIVATE_SG_ID
PRIVATE_INSTANCE_ID=$PRIVATE_INSTANCE_ID
PRIVATE_IP=$PRIVATE_IP
EOF

echo ""
echo "------ PRIVATE INSTANCE SUMMARY ------"
echo "Instance ID : $PRIVATE_INSTANCE_ID"
echo "Private IP  : $PRIVATE_IP"
echo "Public IP   : None"
echo "Type        : t3.micro"
echo "NAT Gateway : $NAT_GW_ID"
echo "---------------------------------------"

echo ""
echo "------ SSH THROUGH BASTION ------"

ssh -i "$KEY" \
    -o ProxyCommand="ssh -i $KEY -W %h:%p ubuntu@$PUBLIC_IP" \
    ubuntu@$PRIVATE_IP