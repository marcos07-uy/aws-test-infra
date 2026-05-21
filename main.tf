module "vpc" {
  source = "./modules/vpc"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  availability_zones   = slice(data.aws_availability_zones.available.names, 0, 2)
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  data_subnet_cidrs    = var.data_subnet_cidrs
  enable_nat_gateway   = var.enable_nat_gateway
}

module "security" {
  source = "./modules/security"

  name_prefix              = local.name_prefix
  vpc_id                   = module.vpc.vpc_id
  allowed_http_cidr_blocks = var.allowed_http_cidr_blocks
  admin_cidr_blocks        = var.admin_cidr_blocks
  enable_ssh               = local.effective_key_pair_name != null
  enable_bastion           = var.enable_bastion
}

module "database" {
  source = "./modules/database"

  name_prefix          = local.name_prefix
  subnet_ids           = module.vpc.data_subnet_ids
  security_group_id    = module.security.database_security_group_id
  db_name              = var.db_name
  db_username          = var.db_username
  db_password          = var.db_password
  db_instance_class    = var.db_instance_class
  allocated_storage_gb = var.db_allocated_storage_gb
  skip_final_snapshot  = var.rds_skip_final_snapshot
}

module "database_secret" {
  source = "./modules/secrets"

  name_prefix = local.name_prefix
  db_name     = var.db_name
  db_username = var.db_username
  db_password = var.db_password
  db_host     = module.database.db_endpoint
}

module "compute" {
  source = "./modules/compute"

  name_prefix         = local.name_prefix
  subnet_id           = module.vpc.private_subnet_ids[0]
  security_group_id   = module.security.wordpress_security_group_id
  instance_type       = var.instance_type
  key_pair_name       = local.effective_key_pair_name
  root_volume_size_gb = var.root_volume_size_gb
  db_name             = var.db_name
  db_username         = var.db_username
  db_password         = var.db_password
  db_endpoint         = module.database.db_endpoint
  wordpress_version   = var.wordpress_version
}

module "bastion" {
  count  = var.enable_bastion ? 1 : 0
  source = "./modules/bastion"

  name_prefix       = local.name_prefix
  subnet_id         = module.vpc.public_subnet_ids[0]
  security_group_id = module.security.bastion_security_group_id
  instance_type     = var.bastion_instance_type
  key_pair_name     = local.effective_key_pair_name
}

module "alb" {
  source = "./modules/alb"

  name_prefix        = local.name_prefix
  vpc_id             = module.vpc.vpc_id
  public_subnet_ids  = module.vpc.public_subnet_ids
  security_group_id  = module.security.alb_security_group_id
  target_instance_id = module.compute.instance_id
}
