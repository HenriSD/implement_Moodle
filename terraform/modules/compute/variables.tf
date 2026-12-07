# TODO: Preencha ec2_public_key com o conteúdo de ~/.ssh/id_rsa.pub antes de aplicar.

variable "project_name" {
  description = "Prefixo aplicado aos nomes dos recursos."
  type        = string
}

variable "public_subnet_id" {
  description = "ID da subnet pública onde a EC2 será criada."
  type        = string
}

variable "ec2_security_group_id" {
  description = "ID do Security Group da EC2 (sg-app)."
  type        = string
}

variable "ec2_instance_type" {
  description = "Tipo da instância EC2."
  type        = string
  default     = "t3.medium"
}

variable "ec2_public_key" {
  description = "Conteúdo da chave pública OpenSSH (ex: ssh-rsa AAAA...). Usada para criar o aws_key_pair."
  type        = string
  sensitive   = true
}

variable "db_host" {
  description = "Endpoint do RDS PostgreSQL."
  type        = string
}

variable "db_port" {
  description = "Porta do RDS PostgreSQL."
  type        = string
  default     = "5432"
}

variable "db_name" {
  description = "Nome do banco de dados."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário do banco de dados."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha do banco de dados."
  type        = string
  sensitive   = true
}
