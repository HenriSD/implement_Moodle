# TODO: Consume these outputs in the compute and database modules via module references.

output "vpc_id" {
  description = "ID of the VPC created by this module."
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID da subnet pública principal (us-east-1a) onde a EC2 será colocada."
  value       = aws_subnet.public.id
}

output "public_subnet_ids" {
  description = "Lista de IDs das subnets públicas (us-east-1a e us-east-1b)."
  value       = [aws_subnet.public.id, aws_subnet.public_b.id]
}

output "private_subnet_ids" {
  description = "List of private subnet IDs (us-east-1a and us-east-1b) for the RDS DB Subnet Group."
  value       = [aws_subnet.private_a.id, aws_subnet.private_b.id]
}

output "ec2_security_group_id" {
  description = "ID of the EC2 security group (sg-app)."
  value       = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  description = "ID of the RDS security group (sg-db)."
  value       = aws_security_group.rds.id
}
