#!/bin/bash

USER="2341004075"

aws iam create-user --user-name "$USER"

aws iam attach-user-policy \
    --user-name "$USER" \
    --policy-arn arn:aws:iam::aws:policy/AdministratorAccess

aws iam attach-user-policy \
    --user-name "$USER" \
    --policy-arn arn:aws:iam::aws:policy/AmazonEC2FullAccess

aws iam attach-user-policy \
    --user-name "$USER" \
    --policy-arn arn:aws:iam::aws:policy/AmazonS3FullAccess

echo "User report:"
aws iam get-user --user-name "$USER"

echo "Attached policies:"
aws iam list-attached-user-policies --user-name "$USER"

