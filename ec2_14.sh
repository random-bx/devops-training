#!/bin/bash

REGION="ap-southeast-2"
SUBNET="subnet-0d47beeed29b24977"
SG="sg-0cf9aa533ef831131"
KEY="ver"
EMAIL="biswajit.das.63716@gmail.com"

echo ""
echo "------ Finding Latest Ubuntu 24.04 LTS AMI ------"

AMI=$(aws ec2 describe-images \
    --region "$REGION" \
    --owners 099720109477 \
    --filters \
        "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*" \
        "Name=state,Values=available" \
    --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
    --output text)

echo "AMI ID: $AMI"

echo ""
echo "------ Creating EC2 Instance ------"

INSTANCE_ID=$(aws ec2 run-instances \
    --region "$REGION" \
    --image-id "$AMI" \
    --instance-type t3.micro \
    --subnet-id "$SUBNET" \
    --security-group-ids "$SG" \
    --key-name "$KEY" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=monitoring-server}]' \
    --query 'Instances[0].InstanceId' \
    --output text)

echo "Instance ID: $INSTANCE_ID"

echo ""
echo "------ Creating SNS Topic ------"

TOPIC_ARN=$(aws sns create-topic \
    --region "$REGION" \
    --name ec2-alerts \
    --query 'TopicArn' \
    --output text)

echo "SNS Topic: $TOPIC_ARN"

echo ""
echo "------ Creating Email Subscription ------"

aws sns subscribe \
    --region "$REGION" \
    --topic-arn "$TOPIC_ARN" \
    --protocol email \
    --notification-endpoint "$EMAIL" \
    --output text

echo "Confirmation email sent to: $EMAIL"

echo ""
echo "------ Creating CloudWatch Alarm ------"

aws cloudwatch put-metric-alarm \
    --region "$REGION" \
    --alarm-name "EC2-High-CPU-$INSTANCE_ID" \
    --alarm-description "Alarm when EC2 CPU usage exceeds 70 percent" \
    --metric-name CPUUtilization \
    --namespace AWS/EC2 \
    --statistic Average \
    --period 300 \
    --evaluation-periods 1 \
    --threshold 70 \
    --comparison-operator GreaterThanThreshold \
    --dimensions Name=InstanceId,Value="$INSTANCE_ID" \
    --alarm-actions "$TOPIC_ARN"

echo ""
echo "------ MONITORING SUMMARY ------"
echo "Instance ID : $INSTANCE_ID"
echo "Metric      : CPUUtilization"
echo "Threshold   : 70%"
echo "SNS Topic   : $TOPIC_ARN"
echo "Email       : $EMAIL"
echo "Alarm       : EC2-High-CPU-$INSTANCE_ID"
echo "--------------------------------"
echo ""
echo "Confirm the SNS subscription from your email."
