locals {
  name_prefix                 = "${var.project_name}-${var.environment}"
  generated_ssh_key_pair_name = coalesce(var.generated_key_pair_name, "${local.name_prefix}-ssh")
  ssh_private_key_path        = pathexpand(coalesce(var.ssh_private_key_path, "~/.ssh/${local.generated_ssh_key_pair_name}.pem"))
  effective_key_pair_name     = var.create_ssh_key_pair ? aws_key_pair.generated[0].key_name : var.key_pair_name

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
    Lab         = "wordpress-aws-gcp-translation"
  }
}
