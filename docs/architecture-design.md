# Design de Arquitetura — Moodle Docker AWS Challenge

## Visão Geral

Esta solução implanta o Moodle 4.x em uma instância EC2 (`t3.medium`) rodando Docker na AWS, conectada a um banco de dados gerenciado RDS PostgreSQL 15 (`db.t3.micro`) em subnet privada. Toda a infraestrutura é provisionada via Terraform na região `us-east-1` do AWS Academy Learner Lab.

O Moodle é executado em contêiner Docker na EC2, iniciado automaticamente no boot via script `user_data.sh`. A aplicação se conecta ao RDS pelo endpoint interno da VPC — o banco nunca fica exposto à internet. O acesso externo ao Moodle ocorre pela porta 80 do DNS público da EC2, gerado automaticamente pela AWS.

As decisões de arquitetura foram guiadas pelas restrições do Learner Lab: sem criação de IAM roles, sem Route 53, sem ACM e sem CloudFront. O `LabRole` pré-existente é referenciado via data source para a instância EC2.

## Evidências do Ambiente Local

### Docker Compose — containers rodando

![Docker Compose PS](img/dockercomposeps.png)

### Moodle acessível em localhost:8080

![Moodle localhost](img/localhostmoodle.png)

## Diagrama de Arquitetura

```
                        ┌─────────────────────────────────────────────────────┐
                        │           VPC — 10.0.0.0/16  (us-east-1)           │
                        │                                                     │
  🌐 Internet           │  ┌──────────────────────────────────────────────┐  │
       │                │  │   Subnet Pública — 10.0.1.0/24 (us-east-1a) │  │
       │  HTTP :80       │  │                                              │  │
       ▼                │  │  ┌─────────────────────────────────────────┐ │  │
  Internet Gateway ─────┼──┼─▶│  sg-app (EC2 Security Group)           │ │  │
       │                │  │  │  Ingresso: TCP 80 (0.0.0.0/0)          │ │  │
       │                │  │  │  Ingresso: TCP 22 (ssh_allowed_cidr)   │ │  │
       ▼                │  │  │  Egresso:  tudo liberado               │ │  │
  Route Table Pública   │  │  └────────────────────┬────────────────────┘ │  │
  0.0.0.0/0 → IGW       │  │                       │                      │  │
                        │  │  ┌────────────────────▼────────────────────┐ │  │
                        │  │  │  EC2 t3.medium — Amazon Linux 2023      │ │  │
                        │  │  │  Docker + Moodle 4.x (porta 80)        │ │  │
                        │  │  │  IAM: LabRole (via data source)        │ │  │
                        │  │  └────────────────────┬────────────────────┘ │  │
                        │  └───────────────────────┼──────────────────────┘  │
                        │                          │ PostgreSQL :5432         │
                        │  ┌───────────────────────▼──────────────────────┐  │
                        │  │   Subnet Privada A — 10.0.2.0/24 (us-east-1a)│  │
                        │  │                                               │  │
                        │  │  ┌──────────────────────────────────────────┐│  │
                        │  │  │  sg-db (RDS Security Group)              ││  │
                        │  │  │  Ingresso: TCP 5432 ← apenas sg-app      ││  │
                        │  │  └──────────────────┬───────────────────────┘│  │
                        │  │                     │                         │  │
                        │  │  ┌──────────────────▼───────────────────────┐│  │
                        │  │  │  RDS PostgreSQL 15 — db.t3.micro         ││  │
                        │  │  │  20 GB gp2 — publicly_accessible = false ││  │
                        │  │  └──────────────────────────────────────────┘│  │
                        │  └───────────────────────────────────────────────┘  │
                        │                                                     │
                        │  ┌───────────────────────────────────────────────┐  │
                        │  │   Subnet Privada B — 10.0.3.0/24 (us-east-1b)│  │
                        │  │   (DB Subnet Group — 2ª AZ obrigatória)      │  │
                        │  └───────────────────────────────────────────────┘  │
                        └─────────────────────────────────────────────────────┘
```

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.medium` | 2 vCPUs e 4 GB RAM suficientes para o Moodle em carga educacional; disponível no Learn Lab |
| Engine do banco de dados | RDS PostgreSQL 15 | Compatível com o ambiente Docker local (`postgres:15`); suportado no Learn Lab |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível; minimiza consumo de créditos no Lab |
| AMI da EC2 | Amazon Linux 2023 | AMI oficial AWS, suporte nativo a Docker via `dnf`, sem custo adicional |
| Topologia de rede | 1 pública + 2 privadas | EC2 na subnet pública para HTTP/SSH; RDS nas privadas por segurança; 2 AZs exigidas pelo `aws_db_subnet_group` |
| Acesso IAM na EC2 | LabRole via data source | O Learn Lab proíbe criação de IAM roles; `LabRole` pré-existente é referenciado sem criar recursos |
| Acesso externo | DNS público da EC2 porta 80 | Route 53 e ACM não disponíveis no Learn Lab; DNS automático da EC2 é suficiente para o desafio |

## Componentes

### VPC

VPC principal com CIDR `10.0.0.0/16` na região `us-east-1`. `enable_dns_hostnames = true` garante que a EC2 receba um DNS público automático no formato `ec2-X-X-X-X.compute-1.amazonaws.com`, usado para acessar o Moodle sem Route 53.

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso hospedado |
|---|---|---|---|---|
| `public` | Pública | 10.0.1.0/24 | us-east-1a | Instância EC2 (Moodle) |
| `public_b` | Pública | 10.0.4.0/24 | us-east-1b | Subnet pública secundária |
| `private_a` | Privada | 10.0.2.0/24 | us-east-1a | RDS PostgreSQL |
| `private_b` | Privada | 10.0.3.0/24 | us-east-1b | DB Subnet Group (2ª AZ) |

A subnet pública tem `map_public_ip_on_launch = true` para que a EC2 receba IP público automaticamente. As subnets privadas não têm rota para o Internet Gateway.

### Internet Gateway e Route Table

O `aws_internet_gateway` é associado à VPC e referenciado pela `aws_route_table` pública, que contém a rota padrão `0.0.0.0/0 → IGW`. A `aws_route_table_association` vincula apenas a subnet pública a essa tabela — as subnets privadas não têm associação, ficando sem acesso à internet.

### Security Group — EC2

`sg-app` controla o tráfego da instância EC2:
- **Ingresso TCP 80** de `0.0.0.0/0` — Moodle acessível pela internet
- **Ingresso TCP 22** de `var.ssh_allowed_cidr` — SSH restrito ao CIDR configurado
- **Egresso irrestrito** — EC2 precisa acessar internet para instalar Docker e puxar imagens

### Security Group — RDS

`sg-db` controla o tráfego do banco de dados:
- **Ingresso TCP 5432** somente de `aws_security_group.ec2.id` via `security_groups` — nunca `cidr_blocks`
- Nenhuma regra permite acesso externo ao banco; qualquer tentativa direta da internet é bloqueada

### Instância EC2

`t3.medium` com AMI Amazon Linux 2023 na subnet pública. O `user_data.sh` é executado no boot: instala Docker Engine e Compose v2, cria `/opt/moodle/docker/docker-compose.yml` e `.env` com as credenciais do RDS, e executa `docker compose up -d`. O `LabRole` é referenciado via `data "aws_iam_instance_profile"` para permitir que a EC2 acesse serviços AWS sem criar roles IAM.

### RDS PostgreSQL

`db.t3.micro` com PostgreSQL 15, 20 GB gp2, nas subnets privadas. `publicly_accessible = false` impede que o RDS receba IP público. O `aws_db_subnet_group` agrupa `private_a` (us-east-1a) e `private_b` (us-east-1b), atendendo ao requisito mínimo de 2 AZs da AWS.

## Segurança

**Isolamento de rede:** O RDS está em subnets privadas sem rota para o Internet Gateway. Mesmo que alguém descubra o endpoint, não há caminho de rede direto da internet até o banco.

**Security Groups com menor privilégio:** `sg-db` aceita a porta 5432 somente de instâncias associadas ao `sg-app`. Qualquer outra origem é bloqueada automaticamente pela AWS, incluindo `0.0.0.0/0`.

**Credenciais protegidas:** Senhas do RDS e chave SSH são declaradas como `sensitive = true` no Terraform e fornecidas via `terraform.tfvars` (coberto pelo `.gitignore`). O `docker-compose.yml` usa interpolação `${VAR}` — nenhuma senha em texto literal nos arquivos versionados.

**IAM sem privilégios adicionais:** O `LabRole` pré-existente é usado via data source; nenhuma role, policy ou usuário IAM é criado.

## Escalabilidade

**Limitações atuais do Learn Lab:** instância única de EC2 sem Auto Scaling, RDS `db.t3.micro` sem Multi-AZ, sem Load Balancer e sem HTTPS.

**Para produção real,** a arquitetura evoluiria para:
- **Auto Scaling Group** com Launch Template para a EC2, garantindo disponibilidade e escala horizontal
- **Application Load Balancer** na frente das instâncias EC2 com certificado ACM para HTTPS
- **RDS Multi-AZ** com `multi_az = true` para failover automático
- **ElastiCache Redis** para cache de sessões do Moodle em ambientes com múltiplas instâncias
- **Backend Terraform remoto** com S3 + DynamoDB para estado compartilhado em equipe

No Terraform, escalar exigiria adicionar `aws_autoscaling_group`, `aws_lb`, `aws_lb_listener` e `aws_lb_target_group` ao módulo `compute`, e `multi_az = true` ao módulo `database`.

## Custo Estimado

Estimativa para uso contínuo (730 h/mês) na região `us-east-1`, instâncias On-Demand:

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, On-Demand, 730h | ~$30,37 |
| RDS PostgreSQL | `db.t3.micro`, 20 GB gp2, 730h | ~$25,55 |
| Armazenamento EBS (EC2) | 8 GB gp3 (padrão AMI) | ~$0,64 |
| Transferência de dados | ~10 GB saída/mês | ~$0,90 |
| **Total estimado** | | **~$57,46 USD/mês** |

> Referência: [AWS Pricing Calculator](https://calculator.aws/) — valores aproximados de dezembro de 2024, sujeitos a alteração. No AWS Academy Learner Lab os recursos são cobertos pelos créditos do curso e não geram cobrança real.
