variable "region" {
  type    = string
  default = "ap-southeast-2"
}

variable "key_name" {
  type    = string
  default = "ver"
}

variable "private_key_path" {
  type    = string
  default = "ver.pem"
}

variable "app_vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "data_vpc_cidr" {
  type    = string
  default = "10.1.0.0/16"
}

variable "web_subnet_cidr" {
  type    = string
  default = "10.0.1.0/24"
}

variable "app_subnet_cidr" {
  type    = string
  default = "10.0.2.0/24"
}

variable "db_subnet_cidr" {
  type    = string
  default = "10.1.1.0/24"
}

variable "db_subnet_b_cidr" {
  type    = string
  default = "10.1.2.0/24"
}

variable "db_subnet_b_az" {
  type    = string
  default = "ap-southeast-2b"
}

variable "az" {
  type    = string
  default = "ap-southeast-2a"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "image_tag" {
  type    = string
  default = "latest"
}

variable "db_name" {
  type    = string
  default = "nimbuscart"
}

variable "db_user" {
  type    = string
  default = "nimbuscart"
}

variable "db_password" {
  type      = string
  sensitive = true
  default   = "nimbuscart"
}

variable "bastion_user" {
  type    = string
  default = "ubuntu"
}
