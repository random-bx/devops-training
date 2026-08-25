#!/bin/bash

echo ""
echo "------ Finding Existing S3 Bucket ------"

BUCKET=$(aws s3api list-buckets \
    --query "Buckets[0].Name" \
    --output text)

if [ -z "$BUCKET" ] || [ "$BUCKET" == "None" ]; then
    echo "No S3 bucket found."
    exit 1
fi

echo "Bucket: $BUCKET"

echo ""
echo "------ Creating Access Control Policy ------"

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

echo ""
echo "------ Modifying Bucket Policy ------"

aws s3api put-bucket-policy \
    --bucket "$BUCKET" \
    --policy file://bucket-policy.json

if [ $? -eq 0 ]; then
    echo "Access control policy modified successfully."
else
    echo "Failed to modify access control policy."
    exit 1
fi

echo ""
echo "------ Current Bucket Policy ------"

aws s3api get-bucket-policy \
    --bucket "$BUCKET" \
    --query Policy \
    --output text | python3 -m json.tool
