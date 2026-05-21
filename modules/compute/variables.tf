variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "subnet_id" {
  description = "Private subnet ID for the WordPress instance."
  type        = string
}

variable "security_group_id" {
  description = "WordPress instance security group ID."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "key_pair_name" {
  description = "Optional EC2 key pair name."
  type        = string
  default     = null
}

variable "root_volume_size_gb" {
  description = "Root volume size in GB."
  type        = number
}

variable "db_name" {
  description = "WordPress database name."
  type        = string
}

variable "db_username" {
  description = "WordPress database username."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "WordPress database password."
  type        = string
  sensitive   = true
}

variable "db_endpoint" {
  description = "RDS database endpoint address."
  type        = string
}

variable "wordpress_version" {
  description = "Pinned WordPress version to install during bootstrap."
  type        = string
}
