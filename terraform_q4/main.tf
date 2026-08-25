provider "aws" {
  region = "ap-southeast-2"
}

# Create S3 Bucket
resource "aws_s3_bucket" "website" {
  bucket = "biswajit-terraform-web-178756"

  tags = {
    Name = "Terraform Static Website"
  }
}

# Disable Block Public Access
resource "aws_s3_bucket_public_access_block" "website" {
  bucket = aws_s3_bucket.website.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# Enable Static Website Hosting
resource "aws_s3_bucket_website_configuration" "website" {
  bucket = aws_s3_bucket.website.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

# Upload index.html
resource "aws_s3_object" "index" {
  bucket       = aws_s3_bucket.website.id
  key          = "index.html"
  content_type = "text/html"

  content = <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Terraform S3 Website</title>
</head>
<body>
    <h1>Welcome to My Terraform S3 Website</h1>
    <p>This website is hosted using Terraform.</p>
</body>
</html>
EOF
}

# Upload error.html
resource "aws_s3_object" "error" {
  bucket       = aws_s3_bucket.website.id
  key          = "error.html"
  content_type = "text/html"

  content = <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Error</title>
</head>
<body>
    <h1>404 - Page Not Found</h1>
</body>
</html>
EOF
}

# Public Read Policy
resource "aws_s3_bucket_policy" "website" {
  bucket = aws_s3_bucket.website.id

  depends_on = [
    aws_s3_bucket_public_access_block.website
  ]

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = "*"

        Action = "s3:GetObject"

        Resource = "${aws_s3_bucket.website.arn}/*"
      }
    ]
  })
}

# Website URL
output "website_url" {
  value = "http://${aws_s3_bucket.website.bucket}.s3-website-ap-southeast-2.amazonaws.com"
}