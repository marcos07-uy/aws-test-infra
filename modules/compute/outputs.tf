output "instance_id" {
  description = "WordPress EC2 instance ID."
  value       = aws_instance.this.id
}

output "private_ip" {
  description = "WordPress EC2 private IP address."
  value       = aws_instance.this.private_ip
}

