provider "aws" {
  region = "ap-southeast-2"
}

# Get the default VPC
data "aws_vpc" "default" {
  default = true
}

# Get a subnet from the default VPC
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# Get Ubuntu 24.04 AMI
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

resource "aws_instance" "docker_server" {

  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  subnet_id = data.aws_subnets.default.ids[0]

  associate_public_ip_address = true

  key_name = "ver"

  # Existing security group
  vpc_security_group_ids = [
    "sg-0ee99fadeefe0052e"
  ]

  # File provisioner
  provisioner "file" {
    source      = "provisioner.sh"
    destination = "/home/ubuntu/provisioner.sh"

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("../ver.pem")
      host        = self.public_ip
    }
  }

  # Remote execution
  provisioner "remote-exec" {

    inline = [
      "chmod +x /home/ubuntu/provisioner.sh",
      "sudo /home/ubuntu/provisioner.sh"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("../ver.pem")
      host        = self.public_ip
    }
  }

  tags = {
    Name = "Terraform-Docker-Server"
  }
}

output "instance_id" {
  value = aws_instance.docker_server.id
}

output "public_ip" {
  value = aws_instance.docker_server.public_ip
}
