#!/bin/bash

for user in $(aws iam list-users --query 'Users[].UserName' --output text)
do
    echo "-------------------------"
    echo "User: $user"

    ARN=$(aws iam get-user \
        --user-name "$user" \
        --query 'User.Arn' \
        --output text)

    echo "ARN: $ARN"

    echo "Policies:"
    aws iam list-attached-user-policies \
        --user-name "$user" \
        --query 'AttachedPolicies[].PolicyName' \
        --output text
done
