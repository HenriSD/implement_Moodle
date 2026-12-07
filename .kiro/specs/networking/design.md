# Design Document — Módulo Terraform `networking`

## Overview

O módulo `networking` encapsula toda a camada de rede necessária para o desafio Moodle Docker AWS Challenge. Ele cria uma VPC isolada com topologia de três subnets (1 pública + 2 privadas), roteamento de internet para a subnet pública, e dois Security Groups que implementam o princípio do menor privilégio: `sg-app` para a EC2 e `sg-db` para o RDS PostgreSQL.

**Decisões de alto nível:**
- Topologia 1 pública + 2 privadas: a EC2 fica na subnet pública para receber tráfego HTTP; o RDS fica nas subnets privadas, que nunca têm rota para a internet. As duas subnets privadas em AZs distintas são obrigatórias para o `aws_db_subnet_group`.
- O módulo é stateless em relação à aplicação — ele não conhece EC2 nem RDS diretamente; apenas exporta IDs via outputs para que os módulos `compute` e `database` os consumam.
- Nenhum recurso IAM é criado neste módulo. O AWS Learn Lab bloqueia `aws_iam_role` e similares.

## Architecture

```mermaid
graph TD
    INTERNET["🌐 Internet"]

    subgraph VPC["aws_vpc — 10.0.0.0/16"]
        IGW["aws_internet_gateway"]
        RT["aws_route_table (pública)\n0.0.0.0/0 → IGW"]
        RTA["aws_route_table_association\n(public subnet ↔ RT)"]

        subgraph PUB["Subnet Pública — 10.0.1.0/24 (us-east-1a)"]
            SG_EC2["sg-app\nTCP 80: 0.0.0.0/0\nTCP 22: ssh_allowed_cidr\nEgress: tudo"]
        end

        subgraph PRIV1["Subnet Privada — 10.0.2.0/24 (us-east-1a)"]
        end

        subgraph PRIV2["Subnet Privada — 10.0.3.0/24 (us-east-1b)"]
        end

        SG_RDS["sg-db\nTCP 5432: apenas sg-app"]
    end

    INTERNET -->|HTTP :80 / SSH :22| IGW
    IGW --> RT
    RT --> RTA
    RTA --> PUB
    SG_EC2 -->|referencia| SG_RDS
```

## Components and Interfaces

### Arquivo `main.tf`

Contém todos os recursos AWS criados pelo módulo:

| Recurso Terraform | Nome lógico | Descrição |
|---|---|---|
| `aws_vpc` | `main` | VPC principal com CIDR configurável e DNS habilitado |
| `aws_subnet` | `public` | Subnet pública em us-east-1a, IP público automático |
| `aws_subnet` | `private_a` | Subnet privada em us-east-1a para o RDS |
| `aws_subnet` | `private_b` | Subnet privada em us-east-1b para o DB Subnet Group |
| `aws_internet_gateway` | `main` | Gateway de internet associado à VPC |
| `aws_route_table` | `public` | Tabela de rotas com saída 0.0.0.0/0 → IGW |
| `aws_route_table_association` | `public` | Associa a subnet pública à route table pública |
| `aws_security_group` | `ec2` (`sg-app`) | SG da EC2: portas 80 e 22 de entrada, tudo de saída |
| `aws_security_group` | `rds` (`sg-db`) | SG do RDS: porta 5432 somente do SG da EC2 |

### Arquivo `variables.tf`

| Variável | Tipo | Default | Descrição |
|---|---|---|---|
| `project_name` | `string` | — | Prefixo para nomes de recursos (ex: `"moodle-challenge"`) |
| `vpc_cidr` | `string` | `"10.0.0.0/16"` | Bloco CIDR da VPC |
| `ssh_allowed_cidr` | `string` | `"0.0.0.0/0"` | CIDR autorizado para SSH; restringir ao IP do operador em produção |

### Arquivo `outputs.tf`

| Output | Tipo | Valor | Consumidor |
|---|---|---|---|
| `vpc_id` | `string` | `aws_vpc.main.id` | módulos `compute` e `database` |
| `public_subnet_id` | `string` | `aws_subnet.public.id` | módulo `compute` |
| `private_subnet_ids` | `list(string)` | `[aws_subnet.private_a.id, aws_subnet.private_b.id]` | módulo `database` |
| `ec2_security_group_id` | `string` | `aws_security_group.ec2.id` | módulos `compute` e `database` |
| `rds_security_group_id` | `string` | `aws_security_group.rds.id` | módulo `database` |

## Data Models

O módulo não gerencia dados de aplicação. Os "dados" que ele produz são identificadores de recursos AWS exportados como outputs:

```
vpc_id              → string  (ex: "vpc-0abc123def456789a")
public_subnet_id    → string  (ex: "subnet-0abc123def456789a")
private_subnet_ids  → list(string), len = 2
ec2_security_group_id → string
rds_security_group_id → string
```

**Invariante de tamanho:** `private_subnet_ids` sempre terá exatamente 2 elementos — uma por AZ — porque o `aws_db_subnet_group` do módulo `database` exige no mínimo 2 AZs.

## Error Handling

| Situação | Comportamento do Terraform | Mitigação |
|---|---|---|
| CIDR de subnet sobreposto | `terraform apply` falha com `InvalidSubnet.Conflict` | CIDRs fixados no módulo (`10.0.1.0/24`, `10.0.2.0/24`, `10.0.3.0/24`) não se sobrepõem ao CIDR da VPC (`10.0.0.0/16`) |
| Subnet em AZ inexistente | `terraform apply` falha com `InvalidParameterValue` | AZs fixadas em `us-east-1a` e `us-east-1b`, sempre disponíveis no Learn Lab |
| Tentativa de criar recurso IAM | `AccessDenied` no Learn Lab | O módulo não declara nenhum recurso `aws_iam_*` |
| `ssh_allowed_cidr` inválido | `terraform validate` falha | A variável é do tipo `string`; a validação do formato CIDR ocorre no plano |

## Testing Strategy

Os testes de estrutura já existentes no repositório cobrem este módulo:

- **`test_terraform_module_structure.py`** — verifica que `main.tf`, `variables.tf` e `outputs.tf` existem em `terraform/modules/networking/` (Req. 8.1).
- **`test_todo_comments.py`** — verifica que cada arquivo `.tf` contém ao menos um `# TODO:` (Req. 8.4).
- **Workflow `terraform-validate.yml`** — executa `terraform fmt -check` e `terraform validate` em CI (Req. 8.2, 8.3).

Testes adicionais recomendados (integração manual com credenciais AWS):
- `terraform plan` deve listar exatamente 9 recursos a criar (1 VPC + 3 subnets + 1 IGW + 1 RT + 1 RTA + 2 SGs).
- Após `terraform apply`, verificar via console AWS que `sg-db` não tem regra com origem `0.0.0.0/0` na porta 5432.

## Correctness Properties

As propriedades abaixo derivam dos critérios classificados como PROPERTY na análise de aceitação. Para cada uma, o teste valida o arquivo Terraform gerado sem executar `terraform apply` (análise estática com `python` + parsing de HCL).

---

### Property 1: `private_subnet_ids` sempre tem exatamente 2 elementos

_For any valid configuration of the networking module, the `private_subnet_ids` output must be a list of exactly 2 subnet resource references._

```python
# Pseudo-código — parse outputs.tf e verifica a lista
def test_private_subnet_ids_has_exactly_two_elements():
    outputs = parse_hcl("terraform/modules/networking/outputs.tf")
    subnet_list = outputs["private_subnet_ids"]["value"]
    assert len(subnet_list) == 2
```

**Validates: Requirements 3.4**

---

### Property 2: Subnets privadas nunca têm rota para o Internet Gateway

_For any subnet declared as private in the module (private_a, private_b), there must be no `aws_route_table_association` linking it to the public route table that contains a 0.0.0.0/0 → IGW route._

```python
# Pseudo-código — verifica que route_table_association só referencia a subnet pública
def test_private_subnets_have_no_igw_route():
    main = parse_hcl("terraform/modules/networking/main.tf")
    associations = find_resources(main, "aws_route_table_association")
    for assoc in associations:
        subnet_ref = assoc["subnet_id"]
        assert "private" not in subnet_ref, (
            f"Private subnet '{subnet_ref}' must not be associated with the public route table"
        )
```

**Validates: Requirements 4.4**

---

### Property 3: SG do RDS nunca usa CIDR como origem na porta 5432

_For any configuration of sg-db, the ingress rule for port 5432 must reference a security group (via `security_groups`), never a CIDR block. This is a security invariant that must hold regardless of variable values._

```python
# Pseudo-código — verifica que sg-db usa security_groups, não cidr_blocks
def test_rds_sg_port_5432_source_is_security_group_not_cidr():
    main = parse_hcl("terraform/modules/networking/main.tf")
    rds_sg = find_resource(main, "aws_security_group", "rds")
    for ingress in rds_sg["ingress"]:
        if ingress["from_port"] == 5432:
            assert "security_groups" in ingress, "Port 5432 must use security_groups as source"
            assert ingress.get("cidr_blocks") in (None, []), (
                "Port 5432 must NOT use cidr_blocks as source"
            )
```

**Validates: Requirements 6.1, 6.2**

---

### Property 4: SG da EC2 usa a variável `ssh_allowed_cidr` como origem do SSH

_For any value of `ssh_allowed_cidr` passed to the module, the ingress rule for port 22 in sg-app must reference `var.ssh_allowed_cidr`, not a hardcoded CIDR string. This ensures the SSH source is always the configured value._

```python
# Pseudo-código — verifica que a regra SSH referencia a variável
def test_ec2_sg_ssh_uses_variable_not_hardcoded_cidr():
    main = parse_hcl("terraform/modules/networking/main.tf")
    ec2_sg = find_resource(main, "aws_security_group", "ec2")
    for ingress in ec2_sg["ingress"]:
        if ingress["from_port"] == 22:
            cidr_source = ingress.get("cidr_blocks", [""])[0]
            assert "var.ssh_allowed_cidr" in cidr_source, (
                "SSH ingress must use var.ssh_allowed_cidr, not a hardcoded value"
            )
```

**Validates: Requirements 5.2**
