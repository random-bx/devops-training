#!/bin/bash

cat > trust-policy.json <<EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {
                "AWS": "*"
            },
            "Action": "sts:AssumeRole"
        }
    ]
}
EOF

cat > tester-policy.json <<EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": "s3:Get*",
            "Resource": "*"
        }
    ]
}
EOF

aws iam create-role \
    --role-name Tester-role \
    --assume-role-policy-document file://trust-policy.json

aws iam create-policy \
    --policy-name Tester-Policy \
    --policy-document file://tester-policy.json

POLICY_ARN=$(aws iam list-policies \
    --query "Policies[?PolicyName=='Tester-Policy'].Arn" \
    --output text)

aws iam attach-role-policy \
    --role-name Tester-role \
    --policy-arn "$POLICY_ARN"

echo "Tester-role and Tester-Policy created."
