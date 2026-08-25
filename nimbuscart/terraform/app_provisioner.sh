#!/bin/bash

#---- Docker ----

apt update -qq
apt install -y docker.io awscli -qq

systemctl enable docker
systemctl start docker

#---- NimbusCart API ----

if [ -z "${ECR_IMAGE_URI:-}" ] || [ -z "${AWS_REGION:-}" ] || [ -z "${DB_HOST:-}" ] || [ -z "${DB_NAME:-}" ] || [ -z "${DB_USER:-}" ] || [ -z "${DB_PASSWORD:-}" ]; then
  echo "ECR_IMAGE_URI, AWS_REGION, DB_HOST, DB_NAME, DB_USER, and DB_PASSWORD must be set" >&2
  exit 1
fi

aws ecr get-login-password --region "${AWS_REGION}" | \
  docker login --username AWS --password-stdin "${ECR_IMAGE_URI%/*}"
docker pull "${ECR_IMAGE_URI}"

docker rm -f nimbuscart-api 2>/dev/null || true

docker run -d \
  --name nimbuscart-api \
  --restart unless-stopped \
  -e DB_HOST="${DB_HOST}" \
  -e DB_PORT="3306" \
  -e DB_NAME="${DB_NAME}" \
  -e DB_USER="${DB_USER}" \
  -e DB_PASSWORD="${DB_PASSWORD}" \
  -p 8080:8080 \
  "${ECR_IMAGE_URI}"

echo "NimbusCart API started."
