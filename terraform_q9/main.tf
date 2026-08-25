provider "aws" {
  region = "ap-southeast-2"
}

# Backend EC2
resource "aws_instance" "backend" {
  ami           = "ami-0eb87ec7ecb669408"
  instance_type = "t3.micro"
  key_name      = "ver"

  subnet_id = "subnet-03b008ee1214c6496"

  vpc_security_group_ids = [
    "sg-0ddff2947f62922f6"
  ]

  associate_public_ip_address = true

  tags = {
    Name = "Backend"
  }

  provisioner "file" {
    source      = "backend.sh"
    destination = "/tmp/backend.sh"

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./ver.pem")
      host        = self.public_ip
    }
  }

  provisioner "remote-exec" {
    inline = [
      "chmod +x /tmp/backend.sh",
      "sudo /tmp/backend.sh"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./ver.pem")
      host        = self.public_ip
    }
  }
}

# Frontend EC2
resource "aws_instance" "frontend" {
  ami           = "ami-0eb87ec7ecb669408"
  instance_type = "t3.micro"
  key_name      = "ver"

  subnet_id = "subnet-03b008ee1214c6496"

  vpc_security_group_ids = [
    "sg-0ddff2947f62922f6"
  ]

  associate_public_ip_address = true

  tags = {
    Name = "Frontend"
  }

  provisioner "file" {
    source      = "frontend.sh"
    destination = "/tmp/frontend.sh"

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./ver.pem")
      host        = self.public_ip
    }
  }

  provisioner "remote-exec" {
    inline = [
      "chmod +x /tmp/frontend.sh",
      "sudo /tmp/frontend.sh ${aws_instance.backend.public_ip}"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./ver.pem")
      host        = self.public_ip
    }
  }

  depends_on = [
    aws_instance.backend
  ]
}

output "backend_public_ip" {
  value = aws_instance.backend.public_ip
}

output "frontend_public_ip" {
  value = aws_instance.frontend.public_ip
}