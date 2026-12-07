# Networking Security Report — Moodle Terraform Module

**File analysed:** `terraform/modules/networking/main.tf`  
**Date:** 2025-07-16

---

## Summary

The networking module creates two security groups (`sg-app` for EC2 and `sg-db` for RDS). The critical requirement — that the RDS security group never uses `cidr_blocks` as the source for port 5432 — **is satisfied**. The PostgreSQL ingress rule references only `security_groups = [aws_security_group.ec2.id]`, never an IP range. The module does have two lower-severity issues worth addressing before production: SSH on port 22 defaults to open to `0.0.0.0/0`, and the RDS egress rule unnecessarily permits all outbound traffic.

---

## Evidence

### Security Group: `aws_security_group.ec2` (sg-app)

Resource name: `${var.project_name}-ec2-sg`  
Defined at: `main.tf`, lines 85–118

| Direction | Port | Protocol | Source / Destination | Comment |
|-----------|------|----------|----------------------|---------|
| Ingress   | 80   | TCP      | `0.0.0.0/0`          | HTTP from internet — expected for a public web server |
| Ingress   | 22   | TCP      | `var.ssh_allowed_cidr` (default `0.0.0.0/0`) | ⚠️ SSH open to the world by default |
| Egress    | all  | all      | `0.0.0.0/0`          | Unrestricted outbound — common and acceptable for an app server |

The SSH rule source comes from `var.ssh_allowed_cidr`, whose default is `"0.0.0.0/0"` (`variables.tf`, line 16). There is a `TODO` comment in both `variables.tf` and `main.tf` acknowledging this risk.

### Security Group: `aws_security_group.rds` (sg-db)

Resource name: `${var.project_name}-rds-sg`  
Defined at: `main.tf`, lines 121–146

| Direction | Port | Protocol | Source / Destination | Comment |
|-----------|------|----------|----------------------|---------|
| Ingress   | 5432 | TCP      | `aws_security_group.ec2.id` (security group reference) | ✅ No `cidr_blocks` — source is the EC2 SG only |
| Egress    | all  | all      | `0.0.0.0/0`          | ⚠️ Unrestricted outbound — unnecessary for a database |

The ingress rule text (`main.tf`, lines 128–134):

```hcl
ingress {
  description     = "PostgreSQL from EC2 security group only"
  from_port       = 5432
  to_port         = 5432
  protocol        = "tcp"
  security_groups = [aws_security_group.ec2.id]
}
```

There is **no** `cidr_blocks` attribute on this rule. Port 5432 is reachable exclusively from instances that belong to `sg-app`.

### Module outputs (`outputs.tf`)

Both security group IDs are exported (`ec2_security_group_id` and `rds_security_group_id`) so the compute and database modules can consume them without hard-coding IDs.

---

## Conclusions

| Requirement | Status | Evidence |
|-------------|--------|----------|
| RDS SG never uses `cidr_blocks` for port 5432 | ✅ Satisfied | Only `security_groups` attribute present on the RDS ingress rule |
| App traffic restricted to sg-app → sg-db | ✅ Satisfied | SG-to-SG reference enforces that only EC2 instances in sg-app can reach PostgreSQL |
| HTTP (80) open to internet | ✅ Expected | Moodle must be publicly accessible |
| SSH (22) default-open to internet | ⚠️ Risk | Default `ssh_allowed_cidr = "0.0.0.0/0"` |
| RDS unrestricted egress | ⚠️ Minor | RDS has no reason to initiate outbound connections |

---

## Recommendations (do not implement — findings only)

1. **Restrict SSH CIDR at deploy time.** Set `ssh_allowed_cidr` to the operator's specific IP (`/32`) when calling the module. The variable already carries a warning comment; the risk is in the default value. Consider removing the default entirely so the caller is forced to supply a value.

2. **Lock down RDS egress.** Replace the catch-all egress rule on `sg-db` with an explicit deny or, at minimum, limit outbound to the VPC CIDR (`10.0.0.0/16`) or nothing at all. A database that only receives queries has no legitimate reason to open outbound connections to `0.0.0.0/0`.

3. **Enable VPC Flow Logs** (noted as a `TODO` in `main.tf`). Without them, there is no post-hoc visibility into which connections reached or left the database subnet.

4. **Pin availability zones via a variable.** The subnets hard-code `us-east-1a` / `us-east-1b`. Parameterising the AZs makes the module reusable in other regions.
