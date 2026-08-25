#!/bin/bash

REGION="ap-southeast-2"
BUCKET="biswajit-web-$(date +%s)"

echo ""
echo "------ Creating S3 Bucket ------"

aws s3api create-bucket \
    --bucket "$BUCKET" \
    --region "$REGION" \
    --create-bucket-configuration LocationConstraint="$REGION"

echo "Bucket: $BUCKET"

echo ""
echo "------ Creating Web Pages ------"

cat > index.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>S3 Static Website</title>
</head>
<body>
    <h1>Welcome to S3 Static Website</h1>
</body>
</html>
EOF

cat > error.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Error</title>
</head>
<body>
    <h1>Page Not Found</h1>
</body>
</html>
EOF

echo "index.html and error.html created."

echo ""
echo "------ Uploading Files ------"

aws s3 cp index.html s3://"$BUCKET"/
aws s3 cp error.html s3://"$BUCKET"/

echo ""
echo "------ Enabling Static Website Hosting ------"

aws s3 website s3://"$BUCKET"/ \
    --index-document index.html \
    --error-document error.html

echo ""
echo "------ Disabling Block Public Access ------"

aws s3api put-public-access-block \
    --bucket "$BUCKET" \
    --public-access-block-configuration \
    BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false

echo ""
echo "------ Creating Bucket Policy ------"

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

aws s3api put-bucket-policy \
    --bucket "$BUCKET" \
    --policy file://bucket-policy.json

echo ""
echo "------ Static Website Created ------"
echo "Bucket: $BUCKET"
echo "Website: http://$BUCKET.s3-website-$REGION.amazonaws.com"
echo "------------------------------------"
