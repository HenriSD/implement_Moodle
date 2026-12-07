# TODO: Copie terraform.tfvars.example para terraform.tfvars e preencha os valores reais.

variable "aws_region" {
  description = "Região AWS onde os recursos serão criados."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefixo aplicado a todos os recursos."
  type        = string
  default     = "moodle-challenge"
}

variable "ec2_instance_type" {
  description = "Tipo da instância EC2."
  type        = string
  default     = "t3.medium"
}

variable "ec2_public_key" {
  description = "Conteúdo da chave pública SSH (ssh-rsa AAAA...)."
  type        = string
  sensitive   = true
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado para SSH. Restrinja ao seu IP em produção."
  type        = string
  default     = "0.0.0.0/0"
}

variable "db_name" {
  description = "Nome do banco de dados."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário master do RDS."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha master do RDS."
  type        = string
  sensitive   = true
}
