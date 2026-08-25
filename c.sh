#!/bin/bash

REGION="ap-southeast-2"

VPCS=(
    "vpc-01b1a91724525e7d4"
    "vpc-0051f01478781b15f"
)

for VPC_ID in "${VPCS[@]}"; do

    echo ""
    echo "======================================"
    echo "Cleaning VPC: $VPC_ID"
    echo "======================================"

    # Terminate instances
    INSTANCES=$(aws ec2 describe-instances \
        --region "$REGION" \
        --filters \
            "Name=vpc-id,Values=$VPC_ID" \
            "Name=instance-state-name,Values=pending,running,stopping,stopped" \
        --query 'Reservations[].Instances[].InstanceId' \
        --output text)

    if [ -n "$INSTANCES" ]; then
        echo "Terminating instances..."
        aws ec2 terminate-instances \
            --region "$REGION" \
            --instance-ids $INSTANCES >/dev/null

        aws ec2 wait instance-terminated \
            --region "$REGION" \
            --instance-ids $INSTANCES
    fi

    # Delete NAT Gateways
    NAT_GWS=$(aws ec2 describe-nat-gateways \
        --region "$REGION" \
        --filter "Name=vpc-id,Values=$VPC_ID" \
        --query 'NatGateways[?State!=`deleted` && State!=`deleting`].NatGatewayId' \
        --output text)

    for NAT in $NAT_GWS; do
        echo "Deleting NAT Gateway: $NAT"
        aws ec2 delete-nat-gateway \
            --region "$REGION" \
            --nat-gateway-id "$NAT" >/dev/null
    done

    if [ -n "$NAT_GWS" ]; then
        echo "Waiting for NAT Gateways..."
        sleep 30
    fi

    # Delete VPC endpoints
    ENDPOINTS=$(aws ec2 describe-vpc-endpoints \
        --region "$REGION" \
        --filters "Name=vpc-id,Values=$VPC_ID" \
        --query 'VpcEndpoints[].VpcEndpointId' \
        --output text)

    if [ -n "$ENDPOINTS" ]; then
        aws ec2 delete-vpc-endpoints \
            --region "$REGION" \
            --vpc-endpoint-ids $ENDPOINTS
    fi

    # Delete internet gateways
    IGWS=$(aws ec2 describe-internet-gateways \
        --region "$REGION" \
        --filters "Name=attachment.vpc-id,Values=$VPC_ID" \
        --query 'InternetGateways[].InternetGatewayId' \
        --output text)

    for IGW in $IGWS; do
        echo "Detaching IGW: $IGW"

        aws ec2 detach-internet-gateway \
            --region "$REGION" \
            --internet-gateway-id "$IGW" \
            --vpc-id "$VPC_ID" 2>/dev/null

        aws ec2 delete-internet-gateway \
            --region "$REGION" \
            --internet-gateway-id "$IGW" 2>/dev/null
    done

    # Delete subnets
    SUBNETS=$(aws ec2 describe-subnets \
        --region "$REGION" \
        --filters "Name=vpc-id,Values=$VPC_ID" \
        --query 'Subnets[].SubnetId' \
        --output text)

    for SUBNET in $SUBNETS; do
        echo "Deleting subnet: $SUBNET"

        aws ec2 delete-subnet \
            --region "$REGION" \
            --subnet-id "$SUBNET" 2>/dev/null
    done

    # Delete non-main route tables
    ROUTE_TABLES=$(aws ec2 describe-route-tables \
        --region "$REGION" \
        --filters "Name=vpc-id,Values=$VPC_ID" \
        --query 'RouteTables[].{ID:RouteTableId,Main:Associations[?Main==`true`].Main|[0]}' \
        --output text)

    while read -r RT MAIN; do
        if [ "$MAIN" != "True" ] && [ -n "$RT" ]; then
            echo "Deleting route table: $RT"
            aws ec2 delete-route-table \
                --region "$REGION" \
                --route-table-id "$RT" 2>/dev/null
        fi
    done <<< "$ROUTE_TABLES"

    # Delete non-default security groups
    SECURITY_GROUPS=$(aws ec2 describe-security-groups \
        --region "$REGION" \
        --query "SecurityGroups[?VpcId=='$VPC_ID' && GroupName!='default'].GroupId" \
        --output text)

    for SG in $SECURITY_GROUPS; do
        echo "Deleting security group: $SG"
        aws ec2 delete-security-group \
            --region "$REGION" \
            --group-id "$SG" 2>/dev/null
    done

    # Delete VPC
    echo "Deleting VPC: $VPC_ID"

    aws ec2 delete-vpc \
        --region "$REGION" \
        --vpc-id "$VPC_ID"

done

echo ""
echo "------ CLEANUP COMPLETE ------"