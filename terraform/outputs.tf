# TODO: Após terraform apply, use ec2_public_dns para acessar o Moodle: http://<ec2_public_dns>

output "ec2_public_dns" {
  description = "DNS público da EC2 para acessar o Moodle."
  value       = module.compute.ec2_public_dns
}

output "ec2_public_ip" {
  description = "IP público da EC2."
  value       = module.compute.ec2_public_ip
}

output "rds_endpoint" {
  description = "Endpoint do RDS PostgreSQL."
  value       = module.database.rds_endpoint
}

output "vpc_id" {
  description = "ID da VPC criada."
  value       = module.networking.vpc_id
}
