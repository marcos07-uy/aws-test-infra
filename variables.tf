variable "aws_region" {
  description = "AWS region where the lab stack will be deployed."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Short project name used for resource naming."
  type        = string
  default     = "wordpress-lab"
}

variable "environment" {
  description = "Environment name used for resource naming and tags."
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the custom VPC."
  type        = string
  default     = "10.40.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets. Provide at least two for ALB support."
  type        = list(string)
  default     = ["10.40.0.0/24", "10.40.1.0/24"]

  validation {
    condition     = length(var.public_subnet_cidrs) == 2
    error_message = "This lab expects exactly two public subnet CIDR blocks."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private application subnets."
  type        = list(string)
  default     = ["10.40.10.0/24", "10.40.11.0/24"]

  validation {
    condition     = length(var.private_subnet_cidrs) == 2
    error_message = "This lab expects exactly two private subnet CIDR blocks."
  }
}

variable "data_subnet_cidrs" {
  description = "CIDR blocks for data subnets."
  type        = list(string)
  default     = ["10.40.20.0/24", "10.40.21.0/24"]

  validation {
    condition     = length(var.data_subnet_cidrs) == 2
    error_message = "This lab expects exactly two data subnet CIDR blocks."
  }
}

variable "allowed_http_cidr_blocks" {
  description = "CIDR blocks allowed to reach the public Application Load Balancer on HTTP."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "admin_cidr_blocks" {
  description = "CIDR blocks allowed to SSH to the bastion host when SSH access is enabled."
  type        = list(string)
  default     = []
}

variable "key_pair_name" {
  description = "Optional existing EC2 key pair name for SSH access. Leave null to disable SSH."
  type        = string
  default     = null

  validation {
    condition     = !(var.create_ssh_key_pair && var.key_pair_name != null)
    error_message = "Set either key_pair_name or create_ssh_key_pair, not both."
  }

  validation {
    condition     = !var.enable_bastion || var.create_ssh_key_pair || var.key_pair_name != null
    error_message = "When enable_bastion is true, provide an SSH key via key_pair_name or create_ssh_key_pair."
  }
}

variable "create_ssh_key_pair" {
  description = "Whether Terraform should generate an EC2 key pair and write the private key locally."
  type        = bool
  default     = false
}

variable "generated_key_pair_name" {
  description = "Optional override for the generated EC2 key pair name when create_ssh_key_pair is true."
  type        = string
  default     = null
}

variable "ssh_private_key_path" {
  description = "Local filesystem path where Terraform should write the generated private key."
  type        = string
  default     = null
}

variable "enable_nat_gateway" {
  description = "Whether to create a single NAT Gateway for private subnet outbound internet access."
  type        = bool
  default     = true
}

variable "enable_bastion" {
  description = "Whether to create a bastion host in a public subnet for SSH jump access into private instances."
  type        = bool
  default     = false

  validation {
    condition     = !var.enable_bastion || length(var.admin_cidr_blocks) > 0
    error_message = "When enable_bastion is true, admin_cidr_blocks must include at least one trusted source CIDR."
  }
}

variable "bastion_instance_type" {
  description = "EC2 instance type for the bastion host."
  type        = string
  default     = "t3.micro"
}

variable "instance_type" {
  description = "EC2 instance type for the WordPress server."
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size_gb" {
  description = "Root volume size for the WordPress EC2 instance."
  type        = number
  default     = 10
}

variable "db_instance_class" {
  description = "RDS instance class for the WordPress database."
  type        = string
  default     = "db.t4g.micro"
}

variable "db_allocated_storage_gb" {
  description = "Allocated RDS storage in GB."
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Initial WordPress database name."
  type        = string
  default     = "wordpress"
}

variable "db_username" {
  description = "Database administrator username for WordPress."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_username) >= 1
    error_message = "Provide a non-empty database username."
  }
}

variable "db_password" {
  description = "Database password for WordPress. Store carefully because it is written to Terraform state."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 12
    error_message = "Use a database password with at least 12 characters."
  }
}

variable "wordpress_version" {
  description = "Pinned WordPress version to install during EC2 bootstrap."
  type        = string
  default     = "6.8.2"
}

variable "rds_skip_final_snapshot" {
  description = "Skip final snapshot during destroy. Useful for labs, unsafe for production."
  type        = bool
  default     = true
}
