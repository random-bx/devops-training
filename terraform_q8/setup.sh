#!/bin/bash

echo "------ Terraform Init ------"

terraform init

echo ""
echo "------ Terraform Plan ------"

terraform plan

echo ""
echo "------ Terraform Apply ------"

terraform apply -auto-approve

echo ""
echo "------ Outputs ------"

terraform output