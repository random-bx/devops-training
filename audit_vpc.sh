#!/bin/bash

source vars.env

LOG="/var/log/vpc_audit.log"

{
    echo ""
    echo "------ VPC AUDIT ------"
    echo "Time: $(date)"

    echo ""
    echo "------ NAT GATEWAY ------"

    aws ec2 describe-nat-gateways \
        --region "$REGION" \
        --filter "Name=vpc-id,Values=$VPC_ID" \
        --query 'NatGateways[].{ID:NatGatewayId,State:State}' \
        --output table

    echo ""
    echo "------ EC2 INSTANCES ------"

    aws ec2 describe-instances \
        --region "$REGION" \
        --filters "Name=vpc-id,Values=$VPC_ID" \
                  "Name=instance-state-name,Values=pending,running,stopping,stopped" \
        --query 'Reservations[].Instances[].{ID:InstanceId,State:State.Name,Type:InstanceType,PrivateIP:PrivateIpAddress}' \
        --output table

    echo ""
    echo "-------------------------"

} >> "$LOG" 2>&1
