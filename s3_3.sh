#!/bin/bash

REGION="ap-southeast-2"

echo ""
echo "------ Creating Random S3 Bucket ------"

RANDOM_ID=$RANDOM$RANDOM
BUCKET="biswajit-bucket-$RANDOM_ID"

aws s3api create-bucket \
    --bucket "$BUCKET" \
    --region "$REGION" \
    --create-bucket-configuration LocationConstraint="$REGION"

echo "Bucket created."

echo ""
echo "------ Retrieving Bucket Name ------"

BUCKET_NAME=$(aws s3api list-buckets \
    --query "Buckets[?Name=='$BUCKET'].Name" \
    --output text)

echo "Bucket Name: $BUCKET_NAME"

echo ""
echo "------ Copying Script File ------"

aws s3 cp "$0" s3://"$BUCKET_NAME"/

echo "Script copied successfully."

echo ""
echo "------ Bucket Contents ------"

aws s3 ls s3://"$BUCKET_NAME"/

echo ""
echo "------ Deleting Bucket ------"

aws s3 rb s3://"$BUCKET_NAME" --force

echo "Bucket deleted successfully."
