# TODO: Preencha terraform.tfvars com ec2_public_key, db_username e db_password antes do apply.

module "networking" {
  source           = "./modules/networking"
  project_name     = var.project_name
  vpc_cidr         = "10.0.0.0/16"
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

module "database" {
  source                 = "./modules/database"
  project_name           = var.project_name
  private_subnet_ids     = module.networking.private_subnet_ids
  rds_security_group_id  = module.networking.rds_security_group_id
  db_name                = var.db_name
  db_username            = var.db_username
  db_password            = var.db_password
}

module "compute" {
  source                = "./modules/compute"
  project_name          = var.project_name
  public_subnet_id      = module.networking.public_subnet_id
  ec2_security_group_id = module.networking.ec2_security_group_id
  ec2_instance_type     = var.ec2_instance_type
  ec2_public_key        = var.ec2_public_key
  db_host               = module.database.rds_host
  db_port               = tostring(module.database.rds_port)
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
}
