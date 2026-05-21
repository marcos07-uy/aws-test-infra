output "db_endpoint" {
  description = "RDS endpoint address."
  value       = aws_db_instance.this.address
}

output "db_instance_id" {
  description = "RDS instance ID."
  value       = aws_db_instance.this.id
}

