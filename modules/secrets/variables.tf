variable "name_prefix" {
  description = "Prefix used for resource names."
  type        = string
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

variable "db_host" {
  description = "Optional database endpoint host to store in the secret."
  type        = string
  default     = null
}

variable "recovery_window_in_days" {
  description = "Number of days Secrets Manager waits before deleting the secret."
  type        = number
  default     = 0
}
