#!/bin/bash
cat > ec2-trust-policy.json <<EOF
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
    --role-name EC2-S3-FullAccess-Role \
    --assume-role-policy-document file://ec2-trust-policy.json

aws iam attach-role-policy \
    --role-name EC2-S3-FullAccess-Role \
    --policy-arn arn:aws:iam::aws:policy/AmazonEC2FullAccess

aws iam attach-role-policy \
    --role-name EC2-S3-FullAccess-Role \
    --policy-arn arn:aws:iam::aws:policy/AmazonS3FullAccess

echo "EC2-S3-FullAccess-Role created."
echo "EC2 and S3 full access attached."
