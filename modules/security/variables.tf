variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "allowed_http_cidr_blocks" {
  description = "CIDR blocks allowed to reach the ALB."
  type        = list(string)
}

variable "admin_cidr_blocks" {
  description = "CIDR blocks allowed to SSH to the bastion host when enabled."
  type        = list(string)
}

variable "enable_ssh" {
  description = "Whether to create SSH-related ingress rules."
  type        = bool
}

variable "enable_bastion" {
  description = "Whether to create a bastion security group and allow SSH from it to private instances."
  type        = bool
}
