variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
}

variable "subnet_ids" {
  description = "Data subnet IDs for the RDS subnet group."
  type        = list(string)
}

variable "security_group_id" {
  description = "Database security group ID."
  type        = string
}

variable "db_name" {
  description = "Initial database name."
  type        = string
}

variable "db_username" {
  description = "Database administrator username."
  type        = string
}

variable "db_password" {
  description = "Database administrator password."
  type        = string
  sensitive   = true
}

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
}

variable "allocated_storage_gb" {
  description = "Allocated RDS storage in GB."
  type        = number
}

variable "skip_final_snapshot" {
  description = "Whether to skip the final snapshot on destroy."
  type        = bool
}

