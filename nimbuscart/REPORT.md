# NimbusCart

## Application implementation

NimbusCart uses a **Spring Boot 3** REST API with **MySQL**. The API is packaged as one Docker image and runs as one container. It owns database initialization: before its first catalog operation it runs `CREATE TABLE IF NOT EXISTS products (...)`, so neither Terraform nor a developer laptop creates the schema. This keeps `/health` independent of MySQL, as required for infrastructure health checks.

The API exposes only these routes:

| Method | Route | Purpose |
| --- | --- | --- |
| GET | `/health` | Returns `200 {"status":"ok"}` without connecting to MySQL. |
| GET | `/items` | Returns the product catalog as JSON. |
| POST | `/items` | Creates a product from `name`, `price`, and `stock` JSON fields. |

The web page is static HTML/CSS/JavaScript. Nginx serves it locally, while its `/api/` location reverse-proxies to the API and removes the `/api/` prefix (`/api/items` becomes `/items`). In the local Compose setup, nginx addresses the API by the `api` service name. For the AWS web tier, replace `api` in `nginx.conf` with the app EC2 private IP or its private DNS name.

## Run locally

Prerequisite: Docker Engine with Docker Compose v2.

```bash
docker compose up --build
```

Open http://localhost:8088. The named `mysql-data` volume keeps MySQL data between restarts. To start over with an empty catalog, run:

```bash
docker compose down -v
```

Useful verification commands:

```bash
curl http://localhost:8088/api/items
curl -X POST http://localhost:8088/api/items \
  -H 'Content-Type: application/json' \
  -d '{"name":"Cloud Canvas","price":49.00,"stock":12}'
curl http://localhost:8088/api/items
```

`/health` is exposed on the API container at port 8080, so it can be checked independently with `docker compose exec api wget -qO- http://localhost:8080/health`.

## Run without Docker

With MySQL installed and running on your computer, create the empty `nimbuscart` database and application user once. The API itself creates the `products` table; do not create that table manually.

```bash
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS nimbuscart; CREATE USER IF NOT EXISTS 'nimbuscart'@'localhost' IDENTIFIED BY 'nimbuscart'; GRANT ALL PRIVILEGES ON nimbuscart.* TO 'nimbuscart'@'localhost'; FLUSH PRIVILEGES;"
cd app/api
mvn spring-boot:run
```

In a second terminal, serve the frontend and open http://localhost:5500:

```bash
cd app/frontend
python3 -m http.server 5500
```

For this local-only path, the frontend calls Spring Boot directly at `http://localhost:8080`. When nginx serves the frontend in Compose or AWS, it continues to use `/api/items` through the reverse proxy.

## Task B: Terraform automation

`terraform/` provisions the complete three-tier AWS design in `ap-southeast-2` using the existing backend configuration:

- `app-vpc` contains a public web subnet, a private app subnet, an internet gateway, and a NAT gateway.
- `data-vpc` contains two isolated subnets in separate Availability Zones and a single-AZ MySQL RDS instance. It has no NAT gateway or internet gateway.
- VPC peering has explicit routes in both directions. The data VPC return route is required for RDS responses to reach the app tier.
- The app security group permits only web-tier traffic on port 8080; the RDS security group permits only app-tier traffic on port 3306.
- Terraform creates an ECR repository, builds the Spring Boot API image with the assignment's intentional `local-exec` step, pushes it to ECR, and gives the private app EC2 instance an ECR read-only role.
- The web instance is created before the app instance. A final `terraform_data.web_proxy` remote-exec step configures nginx after the app private IP exists, avoiding a dependency cycle.

Run the required automation from the `terraform` directory:

```bash
bash script.sh
```

The AWS account must already contain the S3 state bucket and DynamoDB lock table named in `backend.tf`; backend infrastructure is intentionally kept out of the state it configures.
