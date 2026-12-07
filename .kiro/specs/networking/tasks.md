# Implementation Plan: Módulo Terraform `networking`

## Overview

Implementação do módulo Terraform `networking` para o desafio Moodle Docker AWS Challenge. O módulo cria a camada de rede completa na AWS: VPC, subnets pública e privadas, Internet Gateway, Route Table e dois Security Groups (EC2 e RDS).

## Tasks

- [x] 1. Criar estrutura de arquivos do módulo networking
  - [x] 1.1 Criar o diretório `terraform/modules/networking/`
  - [x] 1.2 Criar `main.tf` com comentário `# TODO:` e blocos de recursos
  - [x] 1.3 Criar `variables.tf` com declarações de variáveis `project_name`, `vpc_cidr`, `ssh_allowed_cidr`
  - [x] 1.4 Criar `outputs.tf` com blocos de outputs para todos os IDs exportados
  _Requirements: 7.1, 7.2, 7.3, 8.1, 8.4_

- [ ] 2. Implementar VPC em main.tf
  - [ ] 2.1 Adicionar recurso `aws_vpc "main"` com `cidr_block = var.vpc_cidr`, `enable_dns_hostnames = true`, `enable_dns_support = true`
  - [ ] 2.2 Adicionar recurso `aws_subnet "public"` com CIDR `10.0.1.0/24`, AZ `us-east-1a`, `map_public_ip_on_launch = true`
  - [ ] 2.3 Adicionar recurso `aws_subnet "private_a"` com CIDR `10.0.2.0/24`, AZ `us-east-1a`, sem `map_public_ip_on_launch`
  - [ ] 2.4 Adicionar recurso `aws_subnet "private_b"` com CIDR `10.0.3.0/24`, AZ `us-east-1b`, sem `map_public_ip_on_launch`
  _Requirements: 1.1, 1.2, 1.3, 2.1, 2.2, 3.1, 3.2, 3.3_

- [ ] 3. Implementar Internet Gateway e roteamento público
  - [ ] 3.1 Adicionar recurso `aws_internet_gateway "main"` com `vpc_id = aws_vpc.main.id`
  - [ ] 3.2 Adicionar recurso `aws_route_table "public"` com rota `0.0.0.0/0` apontando para o IGW
  - [ ] 3.3 Adicionar recurso `aws_route_table_association "public"` associando a subnet pública à route table pública (sem associação para subnets privadas)
  _Requirements: 4.1, 4.2, 4.3, 4.4_

- [ ] 4. Implementar Security Groups
  - [ ] 4.1 Adicionar recurso `aws_security_group "ec2"` com ingress TCP 80 de `0.0.0.0/0`, ingress TCP 22 de `var.ssh_allowed_cidr`, e egress irrestrito
  - [ ] 4.2 Adicionar recurso `aws_security_group "rds"` com ingress TCP 5432 sourced em `security_groups = [aws_security_group.ec2.id]` — nunca `cidr_blocks`
  _Requirements: 5.1, 5.2, 5.3, 5.4, 6.1, 6.2, 6.3_

- [ ] 5. Implementar outputs em outputs.tf
  - [ ] 5.1 Adicionar output `vpc_id = aws_vpc.main.id`
  - [ ] 5.2 Adicionar output `public_subnet_id = aws_subnet.public.id`
  - [ ] 5.3 Adicionar output `private_subnet_ids` como lista com `aws_subnet.private_a.id` e `aws_subnet.private_b.id`
  - [ ] 5.4 Adicionar output `ec2_security_group_id = aws_security_group.ec2.id`
  - [ ] 5.5 Adicionar output `rds_security_group_id = aws_security_group.rds.id`
  _Requirements: 1.4, 2.3, 3.4, 5.4, 6.3_

- [ ] 6. Validar formatação e sintaxe
  - [ ] 6.1 Executar `terraform fmt` no diretório `terraform/modules/networking/` e corrigir qualquer divergência
  - [ ] 6.2 Executar `terraform init -backend=false` e `terraform validate` a partir de `terraform/` e confirmar saída sem erros
  _Requirements: 8.2, 8.3_

- [ ]* 7. Executar terraform plan com credenciais do AWS Learn Lab
  - [ ]* 7.1 Configurar `~/.aws/credentials` com as três credenciais temporárias do Learn Lab
  - [ ]* 7.2 Executar `terraform plan` e confirmar que o plano lista 9 recursos a criar sem erros
  _Requirements: 8.3_

## Notes

- A task 1 está marcada como concluída porque a estrutura de arquivos é criada durante a execução deste plano pelo Kiro.
- A task 7 é opcional (`*`) pois requer credenciais AWS ativas do Learn Lab; pode ser executada manualmente após obter as credenciais no portal AWS Academy.
- O DAG reflete que subnets (2), IGW+rotas (3) e SGs (4) podem ser implementados em paralelo após a estrutura de arquivos existir; outputs (5) dependem de todos os recursos estarem declarados; validação (6) é o checkpoint final antes do plan.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "1.2", "1.3", "1.4"] },
    { "id": 1, "tasks": ["2.1", "2.2", "2.3", "2.4", "3.1", "3.2", "3.3", "4.1", "4.2"] },
    { "id": 2, "tasks": ["5.1", "5.2", "5.3", "5.4", "5.5"] },
    { "id": 3, "tasks": ["6.1", "6.2"] },
    { "id": 4, "tasks": ["7.1", "7.2"] }
  ]
}
```
