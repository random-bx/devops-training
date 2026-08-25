output "security_group_id" {
  value = module.security_group.security_group_id
}

output "instance_ids" {
  value = aws_instance.server[*].id
}

output "public_ips" {
  value = aws_instance.server[*].public_ip
}