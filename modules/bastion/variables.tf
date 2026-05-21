variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "subnet_id" {
  description = "Public subnet ID for the bastion host."
  type        = string
}

variable "security_group_id" {
  description = "Bastion security group ID."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "key_pair_name" {
  description = "EC2 key pair name used for SSH access."
  type        = string
}
