#!/bin/bash

IMAGE="biswajitdas17/devflow:latest"
CONTAINER="devflow"

echo ""
echo "------ Pulling Docker Image ------"

sudo docker pull "$IMAGE"

echo ""
echo "------ Removing Existing Container ------"

sudo docker rm -f "$CONTAINER" 2>/dev/null || true

echo ""
echo "------ Running Application ------"

sudo docker run -d \
    --name "$CONTAINER" \
    -p 8080:8080 \
    "$IMAGE"

echo ""
echo "------ Container Status ------"

sudo docker ps \
    --filter "name=$CONTAINER"

echo ""
echo "------ APPLICATION DEPLOYED ------"
echo "Container : $CONTAINER"
echo "Image     : $IMAGE"
echo "Port      : 8080"