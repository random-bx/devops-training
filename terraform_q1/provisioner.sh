#!/bin/bash

echo "------ Installing Docker ------"

apt update -qq

apt install docker.io -y -qq

systemctl enable docker
systemctl start docker

echo "------ Docker Installed ------"

docker --version

echo ""
echo "------ Pulling Nginx ------"

docker pull nginx:latest

echo ""
echo "------ Running Nginx ------"

docker rm -f nginx 2>/dev/null || true

docker run -d \
    --name nginx \
    -p 80:80 \
    nginx:latest

echo ""
echo "------ Pulling MySQL ------"

docker pull mysql:8.0

echo ""
echo "------ Running MySQL ------"

docker rm -f mysql 2>/dev/null || true

docker run -d \
    --name mysql \
    -e MYSQL_ROOT_PASSWORD=root123 \
    -p 3306:3306 \
    mysql:8.0

echo ""
echo "------ Containers ------"

docker ps

echo ""
echo "------ Provisioning Completed ------"
