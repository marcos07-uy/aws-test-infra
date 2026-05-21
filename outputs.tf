output "wordpress_url" {
  description = "Public URL for the WordPress site."
  value       = "http://${module.alb.alb_dns_name}"
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer."
  value       = module.alb.alb_dns_name
}

output "vpc_id" {
  description = "ID of the custom VPC."
  value       = module.vpc.vpc_id
}

output "wordpress_instance_id" {
  description = "ID of the WordPress EC2 instance."
  value       = module.compute.instance_id
}

output "wordpress_private_ip" {
  description = "Private IP address of the WordPress EC2 instance."
  value       = module.compute.private_ip
}

output "database_endpoint" {
  description = "RDS database endpoint."
  value       = module.database.db_endpoint
}

output "database_credentials_secret_arn" {
  description = "ARN of the Secrets Manager secret containing database credentials."
  value       = module.database_secret.database_credentials_secret_arn
}

output "effective_key_pair_name" {
  description = "EC2 key pair name attached to the WordPress instance, if SSH key access is enabled."
  value       = local.effective_key_pair_name
}

output "generated_private_key_path" {
  description = "Local path where Terraform writes the generated private key when create_ssh_key_pair is enabled."
  value       = var.create_ssh_key_pair ? local.ssh_private_key_path : null
}

output "bastion_instance_id" {
  description = "Bastion EC2 instance ID, if enabled."
  value       = var.enable_bastion ? module.bastion[0].instance_id : null
}

output "bastion_public_ip" {
  description = "Bastion public IP address, if enabled."
  value       = var.enable_bastion ? module.bastion[0].public_ip : null
}

output "bastion_public_dns" {
  description = "Bastion public DNS name, if enabled."
  value       = var.enable_bastion ? module.bastion[0].public_dns : null
}

output "wordpress_ssh_via_bastion_command" {
  description = "Example SSH command to reach the WordPress instance through the bastion host."
  value = var.enable_bastion && local.effective_key_pair_name != null ? (
    var.create_ssh_key_pair ? format(
      "ssh -i %s -J ec2-user@%s ec2-user@%s",
      local.ssh_private_key_path,
      module.bastion[0].public_dns,
      module.compute.private_ip
      ) : format(
      "ssh -J ec2-user@%s ec2-user@%s",
      module.bastion[0].public_dns,
      module.compute.private_ip
    )
  ) : null
}
