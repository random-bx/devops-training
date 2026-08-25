provider "aws" {
  region = "ap-southeast-2"
}

# Create IAM User
resource "aws_iam_user" "admin_user" {
  name = "terraform-admin-user"

  tags = {
    Name = "Terraform Admin User"
  }
}

# Administrative Access
resource "aws_iam_user_policy_attachment" "admin" {
  user       = aws_iam_user.admin_user.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

# EC2 Full Access
resource "aws_iam_user_policy_attachment" "ec2" {
  user       = aws_iam_user.admin_user.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2FullAccess"
}

output "iam_user" {
  value = aws_iam_user.admin_user.name
}