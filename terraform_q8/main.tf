provider "aws" {
  region = "ap-southeast-2"
}

module "security_group" {
  source = "./modules/security_group"

  security_group_name = "terraform-ssh-https-sg"
  vpc_id              = "vpc-05f2c8b9656a6e3a1"
}

resource "aws_instance" "server" {
  count = 2

  ami           = "ami-0eb87ec7ecb669408"
  instance_type = "t3.micro"
  key_name      = "ver"

  subnet_id = "subnet-03b008ee1214c6496"

  vpc_security_group_ids = [
    module.security_group.security_group_id
  ]

  associate_public_ip_address = true

  tags = {
    Name = "Terraform-Server-${count.index + 1}"
  }
}