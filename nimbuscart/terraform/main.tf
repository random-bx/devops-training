provider "aws" { region = var.region }

# Public web and private app tiers live in app-vpc. MySQL RDS lives in isolated data-vpc.
resource "aws_vpc" "app_vpc" {
  cidr_block           = var.app_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "app-vpc" }
}
resource "aws_vpc" "data_vpc" {
  cidr_block           = var.data_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "data-vpc" }
}
resource "aws_subnet" "web_subnet" {
  vpc_id                  = aws_vpc.app_vpc.id
  cidr_block              = var.web_subnet_cidr
  availability_zone       = var.az
  map_public_ip_on_launch = true
  tags                    = { Name = "web-public-subnet" }
}
resource "aws_subnet" "app_subnet" {
  vpc_id            = aws_vpc.app_vpc.id
  cidr_block        = var.app_subnet_cidr
  availability_zone = var.az
  tags              = { Name = "app-private-subnet" }
}
# RDS subnet groups require two subnets in different AZs, even for single-AZ RDS.
resource "aws_subnet" "db_subnet_a" {
  vpc_id            = aws_vpc.data_vpc.id
  cidr_block        = var.db_subnet_cidr
  availability_zone = var.az
  tags              = { Name = "db-isolated-subnet-a" }
}
resource "aws_subnet" "db_subnet_b" {
  vpc_id            = aws_vpc.data_vpc.id
  cidr_block        = var.db_subnet_b_cidr
  availability_zone = var.db_subnet_b_az
  tags              = { Name = "db-isolated-subnet-b" }
}

resource "aws_internet_gateway" "app_igw" {
  vpc_id = aws_vpc.app_vpc.id
  tags   = { Name = "app-vpc-igw" }
}
resource "aws_route_table" "web_rt" {
  vpc_id = aws_vpc.app_vpc.id
  tags   = { Name = "web-public-rt" }
}
resource "aws_route" "web_internet_route" {
  route_table_id         = aws_route_table.web_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.app_igw.id
}
resource "aws_route_table_association" "web_rt_assoc" {
  subnet_id      = aws_subnet.web_subnet.id
  route_table_id = aws_route_table.web_rt.id
}
resource "aws_eip" "nat_eip" {
  domain = "vpc"
  tags   = { Name = "app-nat-eip" }
}
resource "aws_nat_gateway" "app_nat" {
  allocation_id = aws_eip.nat_eip.id
  subnet_id     = aws_subnet.web_subnet.id
  depends_on    = [aws_internet_gateway.app_igw]
  tags          = { Name = "app-nat-gateway" }
}
resource "aws_route_table" "app_private_rt" {
  vpc_id = aws_vpc.app_vpc.id
  tags   = { Name = "app-private-rt" }
}
resource "aws_route" "app_nat_route" {
  route_table_id         = aws_route_table.app_private_rt.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.app_nat.id
}
resource "aws_route_table_association" "app_private_rt_assoc" {
  subnet_id      = aws_subnet.app_subnet.id
  route_table_id = aws_route_table.app_private_rt.id
}
resource "aws_route_table" "db_rt" {
  vpc_id = aws_vpc.data_vpc.id
  tags   = { Name = "db-isolated-rt" }
}
resource "aws_route_table_association" "db_rt_assoc_a" {
  subnet_id      = aws_subnet.db_subnet_a.id
  route_table_id = aws_route_table.db_rt.id
}
resource "aws_route_table_association" "db_rt_assoc_b" {
  subnet_id      = aws_subnet.db_subnet_b.id
  route_table_id = aws_route_table.db_rt.id
}

resource "aws_vpc_peering_connection" "app_to_data" {
  vpc_id      = aws_vpc.app_vpc.id
  peer_vpc_id = aws_vpc.data_vpc.id
  auto_accept = true
  tags        = { Name = "app-to-data-peering" }
}
resource "aws_route" "app_to_data_route" {
  route_table_id            = aws_route_table.app_private_rt.id
  destination_cidr_block    = var.data_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.app_to_data.id
}
# Required peering return route: without this, RDS replies cannot reach the app VPC.
resource "aws_route" "data_to_app_route" {
  route_table_id            = aws_route_table.db_rt.id
  destination_cidr_block    = var.app_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.app_to_data.id
}

resource "aws_security_group" "web_sg" {
  name   = "nimbuscart-web-sg"
  vpc_id = aws_vpc.app_vpc.id
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "nimbuscart-web-sg" }
}
resource "aws_security_group" "app_sg" {
  name   = "nimbuscart-app-sg"
  vpc_id = aws_vpc.app_vpc.id
  ingress {
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }
  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "nimbuscart-app-sg" }
}
resource "aws_security_group" "db_sg" {
  name   = "nimbuscart-db-sg"
  vpc_id = aws_vpc.data_vpc.id
  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "nimbuscart-db-sg" }
}

resource "aws_db_subnet_group" "nimbuscart" {
  name       = "nimbuscart-db-subnet-group"
  subnet_ids = [aws_subnet.db_subnet_a.id, aws_subnet.db_subnet_b.id]
  tags       = { Name = "nimbuscart-db-subnet-group" }
}
resource "aws_db_instance" "mysql" {
  identifier             = "nimbuscart-mysql"
  engine                 = "mysql"
  instance_class         = var.db_instance_class
  allocated_storage      = 20
  storage_type           = "gp3"
  db_name                = var.db_name
  username               = var.db_user
  password               = var.db_password
  port                   = 3306
  db_subnet_group_name   = aws_db_subnet_group.nimbuscart.name
  vpc_security_group_ids = [aws_security_group.db_sg.id]
  publicly_accessible    = false
  multi_az               = false
  skip_final_snapshot    = true
  deletion_protection    = false
  tags                   = { Name = "nimbuscart-mysql" }
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
  filter {
    name   = "state"
    values = ["available"]
  }
}
resource "aws_iam_role" "app_ec2" {
  name               = "nimbuscart-app-ec2-role"
  assume_role_policy = jsonencode({ Version = "2012-10-17", Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }] })
}
resource "aws_iam_role_policy_attachment" "app_ecr_read" {
  role       = aws_iam_role.app_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}
resource "aws_iam_instance_profile" "app_ec2" {
  name = "nimbuscart-app-ec2-profile"
  role = aws_iam_role.app_ec2.name
}
resource "aws_ecr_repository" "api" {
  name                 = "nimbuscart-api"
  image_tag_mutability = "MUTABLE"
  image_scanning_configuration {
    scan_on_push = true
  }
  force_delete = true
}

# Terraform cannot track local image contents. These hashes repeat the intentional
# local-exec image build whenever the Dockerfile or Spring Boot source changes.
resource "terraform_data" "api_image" {
  triggers_replace = {
    dockerfile = filesha256("${path.module}/../Dockerfile")
    api_source = sha256(join("", [for source in sort(fileset("${path.module}/../app/api", "**")) : filesha256("${path.module}/../app/api/${source}") if !startswith(source, "target/")]))
    repository = aws_ecr_repository.api.repository_url
    tag        = var.image_tag
  }
  provisioner "local-exec" {
    working_dir = "${path.module}/.."
    command     = <<-EOT
      aws ecr get-login-password --region ${var.region} | docker login --username AWS --password-stdin ${aws_ecr_repository.api.repository_url}
      docker build --platform linux/amd64 --tag ${aws_ecr_repository.api.repository_url}:${var.image_tag} --file Dockerfile .
      docker push ${aws_ecr_repository.api.repository_url}:${var.image_tag}
    EOT
  }
}

# Web is built independently of App. This removes the original web -> app -> web cycle.
resource "aws_instance" "web" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.web_subnet.id
  vpc_security_group_ids      = [aws_security_group.web_sg.id]
  key_name                    = var.key_name
  associate_public_ip_address = true
  depends_on                  = [aws_route_table_association.web_rt_assoc]
  tags                        = { Name = "nimbuscart-web" }
  provisioner "file" {
    source      = "${path.module}/../app/frontend"
    destination = "/home/ubuntu/frontend"
    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("${path.module}/${var.private_key_path}")
      host        = self.public_ip
    }
  }
  provisioner "file" {
    source      = "${path.module}/web_provisioner.sh"
    destination = "/home/ubuntu/web_provisioner.sh"
    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("${path.module}/${var.private_key_path}")
      host        = self.public_ip
    }
  }
  provisioner "file" {
  source      = var.private_key_path
  destination = "/home/ubuntu/ver.pem"

  connection {
    type        = "ssh"
    user        = "ubuntu"
    private_key = file(var.private_key_path)
    host        = self.public_ip
  }
 }
}

resource "aws_instance" "app" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.app_subnet.id
  vpc_security_group_ids = [aws_security_group.app_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.app_ec2.name
  key_name               = var.key_name
  depends_on             = [aws_route.app_nat_route, aws_route.app_to_data_route, aws_db_instance.mysql, terraform_data.api_image]
  tags                   = { Name = "nimbuscart-app" }
  provisioner "file" {
    source      = "${path.module}/app_provisioner.sh"
    destination = "/home/ubuntu/app_provisioner.sh"
    connection {
      type                = "ssh"
      user                = "ubuntu"
      private_key         = file("${path.module}/${var.private_key_path}")
      host                = self.private_ip
      bastion_host        = aws_instance.web.public_ip
      bastion_user        = var.bastion_user
      bastion_private_key = file("${path.module}/${var.private_key_path}")
    }
  }
  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/ubuntu/app_provisioner.sh",
      "export DB_HOST='${aws_db_instance.mysql.address}'",
      "export DB_NAME='${var.db_name}'",
      "export DB_USER='${var.db_user}'",
      "export DB_PASSWORD='${var.db_password}'",
      "export ECR_IMAGE_URI='${aws_ecr_repository.api.repository_url}:${var.image_tag}'",
      "export AWS_REGION='${var.region}'",
      "sudo -E /home/ubuntu/app_provisioner.sh"
    ]
    connection {
      type                = "ssh"
      user                = "ubuntu"
      private_key         = file("${path.module}/${var.private_key_path}")
      host                = self.private_ip
      bastion_host        = aws_instance.web.public_ip
      bastion_user        = var.bastion_user
      bastion_private_key = file("${path.module}/${var.private_key_path}")
    }
  }
}

# Configure nginx only after App has a private address. This is a one-way final step.
resource "terraform_data" "web_proxy" {
  triggers_replace = {
    web_id = aws_instance.web.id
    app_ip = aws_instance.app.private_ip
    script = filesha256("${path.module}/web_provisioner.sh")
  }
  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/ubuntu/web_provisioner.sh",
      "export APP_PRIVATE_IP='${aws_instance.app.private_ip}'",
      "sudo -E /home/ubuntu/web_provisioner.sh"
    ]
    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("${path.module}/${var.private_key_path}")
      host        = aws_instance.web.public_ip
    }
  }
}
