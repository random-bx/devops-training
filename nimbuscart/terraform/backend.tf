terraform {
  backend "s3" {
    bucket         = "biswajit-nimbuscart-tfstate-884404664696"
    key            = "nimbuscart/terraform.tfstate"
    region         = "ap-southeast-2"
    dynamodb_table = "nimbuscart-terraform-locks"
    encrypt        = true
  }
}