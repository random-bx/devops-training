output "public_ip" {
  value = aws_instance.web.public_ip
}

output "private_ip" {
  value = aws_instance.web.private_ip
}

output "bucket_arn" {
  value = aws_s3_bucket.bucket.arn
}