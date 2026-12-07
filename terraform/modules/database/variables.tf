# TODO: Nunca commite valores reais de db_password — use terraform.tfvars (ignorado pelo .gitignore).

variable "project_name" {
  description = "Prefixo aplicado aos nomes dos recursos."
  type        = string
}

variable "private_subnet_ids" {
  description = "Lista de IDs das subnets privadas (mínimo 2 AZs) para o DB Subnet Group."
  type        = list(string)
}

variable "rds_security_group_id" {
  description = "ID do Security Group do RDS (sg-db)."
  type        = string
}

variable "db_name" {
  description = "Nome do banco de dados criado no RDS."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário master do RDS."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha master do RDS. Use senha forte; forneça via terraform.tfvars."
  type        = string
  sensitive   = true
}

variable "db_instance_class" {
  description = "Classe da instância RDS."
  type        = string
  default     = "db.t3.micro"
}
