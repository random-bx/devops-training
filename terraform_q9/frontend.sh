#!/bin/bash

BACKEND_IP="$1"

echo "------ Frontend Server ------"
echo "Backend IP: $BACKEND_IP"

echo ""
echo "------ Curling Backend ------"

curl http://"$BACKEND_IP"

echo ""
echo "------ Frontend Completed ------"
