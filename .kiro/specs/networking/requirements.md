# Requirements Document

## Introduction

Este documento especifica os requisitos do módulo Terraform `networking` do desafio Moodle Docker AWS Challenge. O módulo é responsável por toda a camada de rede na AWS necessária para hospedar o Moodle em uma instância EC2 conectada a um banco de dados RDS PostgreSQL em subnet privada. A infraestrutura deve ser provisionada na região `us-east-1` do AWS Academy Learner Lab, respeitando suas restrições de permissão.

## Glossary

- **VPC (Virtual Private Cloud):** Rede virtual isolada na AWS onde todos os recursos do projeto são criados.
- **Subnet pública:** Sub-rede com rota para o Internet Gateway; recursos nela podem receber IP público.
- **Subnet privada:** Sub-rede sem rota direta para a internet; usada para isolar o banco de dados.
- **IGW (Internet Gateway):** Componente que permite comunicação entre a VPC e a internet.
- **Route Table:** Tabela de roteamento que define para onde o tráfego de uma subnet é encaminhado.
- **Security Group (SG):** Firewall virtual que controla o tráfego de entrada e saída de recursos AWS.
- **SG-EC2:** Security Group associado à instância EC2 que hospeda o Moodle.
- **SG-RDS:** Security Group associado à instância RDS PostgreSQL.
- **DB Subnet Group:** Agrupamento de subnets privadas em pelo menos duas AZs exigido pelo RDS.
- **AZ (Availability Zone):** Zona de disponibilidade independente dentro de uma região AWS.
- **Terraform Module:** Conjunto de arquivos `.tf` que encapsulam recursos relacionados com entradas, saídas e lógica próprias.
- **AWS Learn Lab:** Ambiente educacional AWS Academy com permissões restritas (sem IAM, Route 53, ACM, CloudFront).
- **CIDR:** Notação de bloco de endereços IP (ex: `10.0.0.0/16`).
- **Output:** Valor exportado por um módulo Terraform para ser consumido por outros módulos.

## Requirements

### Requirement 1: VPC Principal

**User Story:** Como aluno DevOps, quero criar uma VPC isolada com suporte a DNS, para que todos os recursos do projeto existam em uma rede virtual segura e com resolução de nomes funcionando.

#### Acceptance Criteria

1.1 THE networking module SHALL create an `aws_vpc` resource with CIDR block `10.0.0.0/16`.

1.2 THE networking module SHALL enable `enable_dns_hostnames = true` on the VPC so that EC2 instances receive public DNS names automatically.

1.3 THE networking module SHALL enable `enable_dns_support = true` on the VPC.

1.4 THE networking module SHALL export `vpc_id` as an output for consumption by the `compute` and `database` modules.

---

### Requirement 2: Subnet Pública

**User Story:** Como aluno DevOps, quero criar uma subnet pública em `us-east-1a`, para que a instância EC2 possa receber tráfego HTTP da internet e ser acessada via SSH.

#### Acceptance Criteria

2.1 THE networking module SHALL create one public subnet with CIDR `10.0.1.0/24` in Availability Zone `us-east-1a`.

2.2 THE networking module SHALL set `map_public_ip_on_launch = true` on the public subnet so that EC2 instances launched in it receive a public IP automatically.

2.3 THE networking module SHALL export `public_subnet_id` as an output for the `compute` module.

---

### Requirement 3: Subnets Privadas para RDS

**User Story:** Como aluno DevOps, quero criar duas subnets privadas em AZs distintas, para que o DB Subnet Group do RDS possa ser criado com o mínimo de duas zonas de disponibilidade exigido pela AWS.

#### Acceptance Criteria

3.1 THE networking module SHALL create a private subnet with CIDR `10.0.2.0/24` in Availability Zone `us-east-1a`.

3.2 THE networking module SHALL create a second private subnet with CIDR `10.0.3.0/24` in Availability Zone `us-east-1b`.

3.3 THE networking module SHALL NOT set `map_public_ip_on_launch` on private subnets (default `false`), keeping them isolated from direct internet access.

3.4 THE networking module SHALL export `private_subnet_ids` as a list output containing both private subnet IDs for the `database` module.

---

### Requirement 4: Internet Gateway e Roteamento Público

**User Story:** Como aluno DevOps, quero criar um Internet Gateway e uma Route Table pública, para que instâncias na subnet pública possam enviar e receber tráfego da internet.

#### Acceptance Criteria

4.1 THE networking module SHALL create an `aws_internet_gateway` attached to the VPC.

4.2 THE networking module SHALL create an `aws_route_table` with a default route `0.0.0.0/0` pointing to the Internet Gateway.

4.3 THE networking module SHALL create an `aws_route_table_association` linking the public subnet to the public route table.

4.4 WHEN the VPC is created, THE networking module SHALL NOT create any route table association for private subnets to the Internet Gateway, keeping them without outbound internet access.

---

### Requirement 5: Security Group da EC2

**User Story:** Como aluno DevOps, quero criar um Security Group para a EC2 com as portas HTTP e SSH liberadas, para que o Moodle seja acessível na porta 80 e eu possa administrar a instância via SSH com acesso restrito.

#### Acceptance Criteria

5.1 THE networking module SHALL create `sg-app` (`aws_security_group`) attached to the VPC with an ingress rule allowing TCP port 80 from `0.0.0.0/0`.

5.2 THE networking module SHALL add an ingress rule to `sg-app` allowing TCP port 22 from the CIDR provided via variable `ssh_allowed_cidr`.

5.3 THE networking module SHALL add an egress rule to `sg-app` allowing all outbound traffic (`0.0.0.0/0`, all protocols).

5.4 THE networking module SHALL export `ec2_security_group_id` as an output containing the ID of `sg-app`.

---

### Requirement 6: Security Group do RDS

**User Story:** Como aluno DevOps, quero criar um Security Group para o RDS que aceite conexões PostgreSQL somente a partir do Security Group da EC2, para que o banco de dados nunca seja exposto diretamente à internet (princípio do menor privilégio).

#### Acceptance Criteria

6.1 THE networking module SHALL create `sg-db` (`aws_security_group`) attached to the VPC with an ingress rule allowing TCP port 5432 sourced only from `sg-app` (via `security_groups`, not a CIDR block).

6.2 THE networking module SHALL NOT add any ingress rule to `sg-db` with `cidr_blocks = ["0.0.0.0/0"]` on port 5432.

6.3 THE networking module SHALL export `rds_security_group_id` as an output containing the ID of `sg-db`.

---

### Requirement 7: Parametrização via Variáveis

**User Story:** Como aluno DevOps, quero que o módulo seja parametrizável via variáveis Terraform, para que valores como nome do projeto e CIDR de SSH possam ser ajustados sem editar o código diretamente.

#### Acceptance Criteria

7.1 THE networking module SHALL declare a variable `project_name` of type `string` used to prefix resource names (e.g., `"${var.project_name}-vpc"`).

7.2 THE networking module SHALL declare a variable `ssh_allowed_cidr` of type `string` with default `"0.0.0.0/0"` and a description warning that it should be restricted to the operator's IP in production.

7.3 THE networking module SHALL declare a variable `vpc_cidr` of type `string` with default `"10.0.0.0/16"`.

---

### Requirement 8: Qualidade e Conformidade do Código Terraform

**User Story:** Como aluno DevOps, quero que o módulo tenha formatação e sintaxe válidas segundo o Terraform CLI, para que os workflows de CI/CD `terraform fmt -check` e `terraform validate` passem sem erros.

#### Acceptance Criteria

8.1 THE networking module SHALL contain the files `main.tf`, `variables.tf`, and `outputs.tf` within `terraform/modules/networking/`.

8.2 WHEN `terraform fmt -check` is run on the module directory, THE networking module SHALL produce no formatting errors.

8.3 WHEN `terraform validate` is run from the `terraform/` root after `terraform init`, THE networking module SHALL produce no validation errors.

8.4 THE networking module files SHALL each contain at least one `# TODO:` comment guiding future customization, as required by the repository test suite (`test_todo_comments.py`).
