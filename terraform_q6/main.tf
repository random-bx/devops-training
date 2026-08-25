provider "aws" {
  region = "ap-southeast-2"
}

resource "aws_instance" "web" {
  ami           = "ami-0eb87ec7ecb669408"
  instance_type = "t3.micro"
  key_name      = "ver"

  subnet_id = "subnet-03b008ee1214c6496"

  vpc_security_group_ids = [
    "sg-0ddff2947f62922f6"
  ]

  associate_public_ip_address = true

  provisioner "file" {
    source      = "provisioners.sh"
    destination = "/tmp/provisioners.sh"

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./ver.pem")
      host        = self.public_ip
    }
  }

  provisioner "remote-exec" {
    inline = [
      "chmod +x /tmp/provisioners.sh",
      "sudo /tmp/provisioners.sh"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./ver.pem")
      host        = self.public_ip
    }
  }

  tags = {
    Name = "Terraform-Nginx-Server"
  }
}

output "instance_id" {
  value = aws_instance.web.id
}

output "public_ip" {
  value = aws_instance.web.public_ip
}