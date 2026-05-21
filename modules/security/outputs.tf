output "alb_security_group_id" {
  description = "ALB security group ID."
  value       = aws_security_group.alb.id
}

output "wordpress_security_group_id" {
  description = "WordPress EC2 security group ID."
  value       = aws_security_group.wordpress.id
}

output "database_security_group_id" {
  description = "Database security group ID."
  value       = aws_security_group.database.id
}

output "bastion_security_group_id" {
  description = "Bastion security group ID, if the bastion host is enabled."
  value       = try(aws_security_group.bastion[0].id, null)
}
