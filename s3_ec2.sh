#!/bin/bash

REGION="ap-southeast-2"

INSTANCE_TYPE="t3.micro"

KEY_NAME="ver"
KEY_FILE="./ver.pem"

VPC_ID="vpc-05f2c8b9656a6e3a1"
SUBNET_ID="subnet-03b008ee1214c6496"
SECURITY_GROUP_ID="sg-0ddff2947f62922f6"

ROLE_NAME="EC2-S3-Role"
PROFILE_NAME="EC2-S3-Profile"

echo ""
echo "------ Finding AMI ------"

AMI_ID=$(aws ec2 describe-images \
    --region "$REGION" \
    --owners 099720109477 \
    --filters \
        "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*" \
        "Name=state,Values=available" \
    --query 'sort_by(Images,&CreationDate)[-1].ImageId' \
    --output text)

echo "AMI: $AMI_ID"

echo ""
echo "------ Creating IAM Role ------"

cat > trust-policy.json <<EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {
                "Service": "ec2.amazonaws.com"
            },
            "Action": "sts:AssumeRole"
        }
    ]
}
EOF

aws iam create-role \
    --role-name "$ROLE_NAME" \
    --assume-role-policy-document file://trust-policy.json

echo "IAM Role created."

echo ""
echo "------ Attaching S3 Permissions ------"

aws iam attach-role-policy \
    --role-name "$ROLE_NAME" \
    --policy-arn arn:aws:iam::aws:policy/AmazonS3FullAccess

echo "S3 permissions attached."

echo ""
echo "------ Creating Instance Profile ------"

aws iam create-instance-profile \
    --instance-profile-name "$PROFILE_NAME"

aws iam add-role-to-instance-profile \
    --instance-profile-name "$PROFILE_NAME" \
    --role-name "$ROLE_NAME"

echo "Instance profile created."

echo ""
echo "------ Waiting for IAM Role ------"

sleep 10

echo ""
echo "------ Creating EC2 Instance ------"

INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI_ID" \
    --instance-type "$INSTANCE_TYPE" \
    --key-name "$KEY_NAME" \
    --subnet-id "$SUBNET_ID" \
    --security-group-ids "$SECURITY_GROUP_ID" \
    --associate-public-ip-address \
    --iam-instance-profile Name="$PROFILE_NAME" \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Instance ID: $INSTANCE_ID"

echo ""
echo "------ Waiting for Instance ------"

aws ec2 wait instance-running \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID"

echo "Instance running."

echo ""
echo "------ Getting Public DNS ------"

PUBLIC_DNS=$(aws ec2 describe-instances \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].PublicDnsName' \
    --output text)

echo "Public DNS: $PUBLIC_DNS"

echo ""
echo "------ Waiting for SSH ------"

sleep 30

echo ""
echo "------ Copying Remote Script ------"

scp -i "$KEY_FILE" \
    s3_6.sh \
    ubuntu@"$PUBLIC_DNS":~/s3_6.sh

echo ""
echo "------ SSH into EC2 ------"

ssh -i "$KEY_FILE" \
    ubuntu@"$PUBLIC_DNS" \
    "chmod +x ~/s3_6.sh && ~/s3_6.sh"

echo ""
echo "------ Completed ------"

echo "Instance ID: $INSTANCE_ID"
echo "Public DNS: $PUBLIC_DNS"