output "instance_id" {
  description = "Bastion EC2 instance ID."
  value       = aws_instance.this.id
}

output "public_ip" {
  description = "Bastion public IP address."
  value       = aws_instance.this.public_ip
}

output "public_dns" {
  description = "Bastion public DNS name."
  value       = aws_instance.this.public_dns
}

output "private_ip" {
  description = "Bastion private IP address."
  value       = aws_instance.this.private_ip
}
