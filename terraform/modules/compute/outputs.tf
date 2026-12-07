# TODO: Use ec2_public_dns para acessar o Moodle após o apply: http://<ec2_public_dns>

output "ec2_public_dns" {
  description = "DNS público da instância EC2 (use para acessar o Moodle via HTTP)."
  value       = aws_instance.moodle.public_dns
}

output "ec2_public_ip" {
  description = "IP público da instância EC2."
  value       = aws_instance.moodle.public_ip
}

output "ec2_instance_id" {
  description = "ID da instância EC2."
  value       = aws_instance.moodle.id
}
