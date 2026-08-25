#!/bin/bash

REGION="ap-southeast-2"
BUCKET="biswajit-s3-$(date +%s)"

echo ""
echo "------ Creating S3 Bucket ------"

aws s3api create-bucket \
    --bucket "$BUCKET" \
    --region "$REGION" \
    --create-bucket-configuration LocationConstraint="$REGION"

echo "Bucket: $BUCKET"

echo ""
echo "------ Uploading Files ------"

aws s3 cp sample.txt s3://"$BUCKET"/
aws s3 cp data.txt s3://"$BUCKET"/
aws s3 cp errors.log s3://"$BUCKET"/

echo ""
echo "------ Bucket Contents ------"

aws s3 ls s3://"$BUCKET"/

echo ""
echo "------ Disabling Block Public Access ------"

aws s3api put-public-access-block \
    --bucket "$BUCKET" \
    --public-access-block-configuration \
    BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false

if [ $? -ne 0 ]; then
    echo "Failed to disable Block Public Access."
    exit 1
fi

echo "Block Public Access disabled."

echo ""
echo "------ Bucket Policy ------"

cat > bucket-policy.json <<EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": "*",
            "Action": "s3:GetObject",
            "Resource": "arn:aws:s3:::$BUCKET/*"
        }
    ]
}
EOF

if aws s3api put-bucket-policy \
    --bucket "$BUCKET" \
    --policy file://bucket-policy.json
then
    echo "Policy attached successfully."
else
    echo "Failed to attach bucket policy."
    exit 1
fi
