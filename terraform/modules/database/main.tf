# TODO: skip_final_snapshot = true é adequado para o desafio educacional;
# em produção, remova esta linha para manter snapshots de segurança.

# ---------------------------------------------------------------------------
# DB Subnet Group — exige subnets em pelo menos 2 AZs distintas
# ---------------------------------------------------------------------------
resource "aws_db_subnet_group" "moodle" {
  name       = "${var.project_name}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

# ---------------------------------------------------------------------------
# Instância RDS PostgreSQL 15
# ---------------------------------------------------------------------------
resource "aws_db_instance" "moodle" {
  identifier           = "${var.project_name}-db"
  engine               = "postgres"
  engine_version       = "15"
  instance_class       = var.db_instance_class
  allocated_storage    = 20
  storage_type         = "gp2"
  db_name              = var.db_name
  username             = var.db_username
  password             = var.db_password
  db_subnet_group_name = aws_db_subnet_group.moodle.name

  vpc_security_group_ids = [var.rds_security_group_id]

  # RDS nunca exposto à internet — acesso somente pela EC2 na mesma VPC
  publicly_accessible = false

  skip_final_snapshot = true

  tags = {
    Name = "${var.project_name}-db"
  }
}
