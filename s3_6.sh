#!/bin/bash

REGION="ap-southeast-2"

echo ""
echo "------ Installing AWS CLI ------"

sudo apt update -y > /dev/null 2>&1
sudo apt install -y curl unzip > /dev/null 2>&1

curl -fsSL https://awscli.amazonaws.com/v2/install.sh | \
    sudo bash -s -- --system > /dev/null 2>&1

if ! command -v aws > /dev/null 2>&1; then
    echo "AWS CLI installation failed."
    exit 1
fi

echo "AWS CLI installed."

echo ""
echo "------ Creating S3 Bucket ------"

BUCKET="biswajit-remote-$(date +%s)"
ACCESS_POINT="biswajit-ap-$(date +%s)"

if aws s3api create-bucket \
    --bucket "$BUCKET" \
    --region "$REGION" \
    --create-bucket-configuration LocationConstraint="$REGION"
then
    echo "Bucket created: $BUCKET"
else
    echo "Failed to create bucket."
    exit 1
fi

echo ""
echo "------ Getting Account ID ------"

ACCOUNT_ID=$(aws sts get-caller-identity \
    --query Account \
    --output text)

if [ -z "$ACCOUNT_ID" ] || [ "$ACCOUNT_ID" = "None" ]; then
    echo "Failed to get AWS Account ID."
    exit 1
fi

echo "Account ID: $ACCOUNT_ID"

echo ""
echo "------ Creating S3 Access Point ------"

if aws s3control create-access-point \
    --account-id "$ACCOUNT_ID" \
    --name "$ACCESS_POINT" \
    --bucket "$BUCKET" \
    --region "$REGION"
then
    echo "Access Point created: $ACCESS_POINT"
else
    echo "Failed to create Access Point."
    exit 1
fi

echo ""
echo "------ Completed ------"
echo "Bucket: $BUCKET"
echo "Access Point: $ACCESS_POINT"