# TODO: Use rds_endpoint no módulo compute para configurar MOODLE_DATABASE_HOST.

output "rds_endpoint" {
  description = "Endpoint de conexão do RDS (host:porta)."
  value       = aws_db_instance.moodle.endpoint
}

output "rds_host" {
  description = "Host do RDS sem a porta."
  value       = aws_db_instance.moodle.address
}

output "rds_port" {
  description = "Porta do RDS PostgreSQL."
  value       = aws_db_instance.moodle.port
}

output "db_name" {
  description = "Nome do banco de dados."
  value       = aws_db_instance.moodle.db_name
}

output "db_username" {
  description = "Usuário master do banco de dados."
  value       = aws_db_instance.moodle.username
  sensitive   = true
}
