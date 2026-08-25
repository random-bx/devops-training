#!/bin/bash

REGION="ap-southeast-2"
VPC_CIDR="10.0.0.0/16"
PUBLIC_CIDR="10.0.1.0/24"
PRIVATE_CIDR="10.0.2.0/24"
KEY="ver"

create_vpc() {
    if [ -f vars.env ]; then
        source vars.env
    fi

    VPC_ID=$(aws ec2 describe-vpcs \
        --region "$REGION" \
        --filters "Name=cidr-block-association.cidr-block,Values=$VPC_CIDR" \
        --query 'Vpcs[?IsDefault==`false`].VpcId | [0]' \
        --output text)

    if [ "$VPC_ID" = "None" ] || [ -z "$VPC_ID" ]; then
        echo ""
        echo "------ Creating VPC ------"

        VPC_ID=$(aws ec2 create-vpc \
            --region "$REGION" \
            --cidr-block "$VPC_CIDR" \
            --query 'Vpc.VpcId' \
            --output text)

        aws ec2 create-tags \
            --region "$REGION" \
            --resources "$VPC_ID" \
            --tags Key=Name,Value=provision-vpc

        echo "VPC ID: $VPC_ID"
    else
        echo ""
        echo "VPC already exists: $VPC_ID"
    fi

    cat > vars.env <<EOF
REGION=$REGION
VPC_ID=$VPC_ID
EOF
}

create_subnets() {
    source vars.env

    AZ=$(aws ec2 describe-availability-zones \
        --region "$REGION" \
        --query 'AvailabilityZones[0].ZoneName' \
        --output text)

    PUBLIC_SUBNET_ID=$(aws ec2 describe-subnets \
        --region "$REGION" \
        --filters \
            "Name=vpc-id,Values=$VPC_ID" \
            "Name=cidr-block,Values=$PUBLIC_CIDR" \
        --query 'Subnets[0].SubnetId' \
        --output text)

    if [ "$PUBLIC_SUBNET_ID" = "None" ] || [ -z "$PUBLIC_SUBNET_ID" ]; then
        PUBLIC_SUBNET_ID=$(aws ec2 create-subnet \
            --region "$REGION" \
            --vpc-id "$VPC_ID" \
            --cidr-block "$PUBLIC_CIDR" \
            --availability-zone "$AZ" \
            --query 'Subnet.SubnetId' \
            --output text)

        echo "Public Subnet: $PUBLIC_SUBNET_ID"
    else
        echo "Public Subnet already exists: $PUBLIC_SUBNET_ID"
    fi

    PRIVATE_SUBNET_ID=$(aws ec2 describe-subnets \
        --region "$REGION" \
        --filters \
            "Name=vpc-id,Values=$VPC_ID" \
            "Name=cidr-block,Values=$PRIVATE_CIDR" \
        --query 'Subnets[0].SubnetId' \
        --output text)

    if [ "$PRIVATE_SUBNET_ID" = "None" ] || [ -z "$PRIVATE_SUBNET_ID" ]; then
        PRIVATE_SUBNET_ID=$(aws ec2 create-subnet \
            --region "$REGION" \
            --vpc-id "$VPC_ID" \
            --cidr-block "$PRIVATE_CIDR" \
            --availability-zone "$AZ" \
            --query 'Subnet.SubnetId' \
            --output text)

        echo "Private Subnet: $PRIVATE_SUBNET_ID"
    else
        echo "Private Subnet already exists: $PRIVATE_SUBNET_ID"
    fi

    cat >> vars.env <<EOF
AZ=$AZ
PUBLIC_SUBNET_ID=$PUBLIC_SUBNET_ID
PRIVATE_SUBNET_ID=$PRIVATE_SUBNET_ID
EOF
}

setup_igw_and_route() {
    source vars.env

    echo ""
    echo "------ Setting Up IGW ------"

    IGW_ID=$(aws ec2 describe-internet-gateways \
        --region "$REGION" \
        --filters "Name=attachment.vpc-id,Values=$VPC_ID" \
        --query 'InternetGateways[0].InternetGatewayId' \
        --output text)

    if [ "$IGW_ID" = "None" ] || [ -z "$IGW_ID" ]; then
        IGW_ID=$(aws ec2 create-internet-gateway \
            --region "$REGION" \
            --query 'InternetGateway.InternetGatewayId' \
            --output text)

        aws ec2 attach-internet-gateway \
            --region "$REGION" \
            --vpc-id "$VPC_ID" \
            --internet-gateway-id "$IGW_ID"

        echo "IGW created: $IGW_ID"
    else
        echo "IGW already exists: $IGW_ID"
    fi

    PUBLIC_RT_ID=$(aws ec2 describe-route-tables \
        --region "$REGION" \
        --filters \
            "Name=vpc-id,Values=$VPC_ID" \
            "Name=association.subnet-id,Values=$PUBLIC_SUBNET_ID" \
        --query 'RouteTables[0].RouteTableId' \
        --output text)

    if [ "$PUBLIC_RT_ID" = "None" ] || [ -z "$PUBLIC_RT_ID" ]; then

        PUBLIC_RT_ID=$(aws ec2 create-route-table \
            --region "$REGION" \
            --vpc-id "$VPC_ID" \
            --query 'RouteTable.RouteTableId' \
            --output text)

        aws ec2 create-route \
            --region "$REGION" \
            --route-table-id "$PUBLIC_RT_ID" \
            --destination-cidr-block 0.0.0.0/0 \
            --gateway-id "$IGW_ID" >/dev/null

        aws ec2 associate-route-table \
            --region "$REGION" \
            --route-table-id "$PUBLIC_RT_ID" \
            --subnet-id "$PUBLIC_SUBNET_ID" >/dev/null

        echo "Public Route Table: $PUBLIC_RT_ID"
    else
        echo "Public Route Table already exists: $PUBLIC_RT_ID"
    fi

    cat >> vars.env <<EOF
IGW_ID=$IGW_ID
PUBLIC_RT_ID=$PUBLIC_RT_ID
EOF
}

setup_nat_and_route() {
    source vars.env

    echo ""
    echo "------ Setting Up NAT Gateway ------"

    NAT_GW_ID=$(aws ec2 describe-nat-gateways \
        --region "$REGION" \
        --filter \
            "Name=vpc-id,Values=$VPC_ID" \
            "Name=state,Values=available,pending" \
        --query 'NatGateways[0].NatGatewayId' \
        --output text)

    if [ "$NAT_GW_ID" = "None" ] || [ -z "$NAT_GW_ID" ]; then

        ALLOCATION_ID=$(aws ec2 allocate-address \
            --region "$REGION" \
            --domain vpc \
            --query 'AllocationId' \
            --output text)

        NAT_GW_ID=$(aws ec2 create-nat-gateway \
            --region "$REGION" \
            --subnet-id "$PUBLIC_SUBNET_ID" \
            --allocation-id "$ALLOCATION_ID" \
            --query 'NatGateway.NatGatewayId' \
            --output text)

        echo "NAT Gateway: $NAT_GW_ID"
        echo "Waiting for NAT Gateway..."

        aws ec2 wait nat-gateway-available \
            --region "$REGION" \
            --nat-gateway-ids "$NAT_GW_ID"

    else
        echo "NAT Gateway already exists: $NAT_GW_ID"
    fi

    PRIVATE_RT_ID=$(aws ec2 describe-route-tables \
        --region "$REGION" \
        --filters \
            "Name=vpc-id,Values=$VPC_ID" \
            "Name=association.subnet-id,Values=$PRIVATE_SUBNET_ID" \
        --query 'RouteTables[0].RouteTableId' \
        --output text)

    if [ "$PRIVATE_RT_ID" = "None" ] || [ -z "$PRIVATE_RT_ID" ]; then

        PRIVATE_RT_ID=$(aws ec2 create-route-table \
            --region "$REGION" \
            --vpc-id "$VPC_ID" \
            --query 'RouteTable.RouteTableId' \
            --output text)

        aws ec2 create-route \
            --region "$REGION" \
            --route-table-id "$PRIVATE_RT_ID" \
            --destination-cidr-block 0.0.0.0/0 \
            --nat-gateway-id "$NAT_GW_ID" >/dev/null

        aws ec2 associate-route-table \
            --region "$REGION" \
            --route-table-id "$PRIVATE_RT_ID" \
            --subnet-id "$PRIVATE_SUBNET_ID" >/dev/null

        echo "Private Route Table: $PRIVATE_RT_ID"
    else
        echo "Private Route Table already exists: $PRIVATE_RT_ID"
    fi

    cat >> vars.env <<EOF
NAT_GW_ID=$NAT_GW_ID
PRIVATE_RT_ID=$PRIVATE_RT_ID
EOF
}

launch_instances() {
    source vars.env

    echo ""
    echo "------ Checking Instances ------"

    PUBLIC_INSTANCE_ID=$(aws ec2 describe-instances \
        --region "$REGION" \
        --filters \
            "Name=subnet-id,Values=$PUBLIC_SUBNET_ID" \
            "Name=instance-state-name,Values=pending,running,stopping,stopped" \
        --query 'Reservations[].Instances[0].InstanceId' \
        --output text)

    if [ "$PUBLIC_INSTANCE_ID" = "None" ] || [ -z "$PUBLIC_INSTANCE_ID" ]; then
        echo "No public instance found."
        echo "Use the Q6 script to launch the public instance."
    else
        echo "Public Instance: $PUBLIC_INSTANCE_ID"
    fi

    PRIVATE_INSTANCE_ID=$(aws ec2 describe-instances \
        --region "$REGION" \
        --filters \
            "Name=subnet-id,Values=$PRIVATE_SUBNET_ID" \
            "Name=instance-state-name,Values=pending,running,stopping,stopped" \
        --query 'Reservations[].Instances[0].InstanceId' \
        --output text)

    if [ "$PRIVATE_INSTANCE_ID" = "None" ] || [ -z "$PRIVATE_INSTANCE_ID" ]; then
        echo "No private instance found."
    else
        echo "Private Instance: $PRIVATE_INSTANCE_ID"
    fi
}

create_vpc
create_subnets
setup_igw_and_route
setup_nat_and_route
launch_instances

echo ""
echo "------ VPC PROVISIONING COMPLETE ------"
echo ""
cat vars.env
echo ""
echo "----------------------------------------"
