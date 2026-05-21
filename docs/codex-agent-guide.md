# Codex Agent Guide

This guide explains how the Terraform code in this repository works so a future Codex Agent CLI session can understand, review, and safely modify it.

## Current Session State

As of the latest Codex session, the repository has already been reviewed and updated in several important ways:

- Database credentials are now required inputs. `db_username` no longer falls back to a default value.
- WordPress bootstrap is pinned to a specific `wordpress_version`.
- The WordPress EC2 instance uses `user_data_replace_on_change = true` so DB credential or endpoint changes force replacement and keep `wp-config.php` aligned with Terraform.
- The stack now supports a bastion-based SSH path into the private subnet.
- Terraform can generate an EC2 key pair, import it into AWS, and write the private key to `~/.ssh/` through `ssh.tf`.
- The GCP-to-AWS translation docs were updated to describe the bastion pattern.

The intended current lab profile is in `tfvars/lab.tfvar`:

- `enable_bastion = true`
- `create_ssh_key_pair = true`
- `admin_cidr_blocks = []` by default and must be set to the user's current public IP CIDR before apply

Nothing has been applied yet from this bastion-enabled configuration during the Codex session. The infrastructure and SSH key creation logic exist in code, but the bastion host, generated EC2 key pair, and local private key file are only created when the user runs:

```bash
terraform apply -var-file="tfvars/lab.tfvar"
```

### Known Validation Limitation In This Environment

`terraform init` succeeds and the module/provider set is installed locally, but `terraform validate` still fails in this Codex environment because the Terraform providers cannot start correctly here. This appears to be an environment/plugin runtime issue rather than a Terraform syntax issue in the repo.

Future agents should not treat the current `terraform validate` failure as proof that the bastion changes are wrong. Re-run validation in a normal local shell or CI environment if confirmation is needed.

### Likely Next Step

If the user resumes from this point, the most likely next action is:

1. Set `admin_cidr_blocks` in `tfvars/lab.tfvar` to the user's current public IP in `/32` form.
2. Ensure `scripts/export-db-secrets.sh` is sourced so `TF_VAR_db_username` and `TF_VAR_db_password` are present.
3. Run `terraform plan -var-file="tfvars/lab.tfvar"`.
4. If the plan looks correct, run `terraform apply -var-file="tfvars/lab.tfvar"`.

After apply, the important outputs to use are:

- `bastion_public_dns`
- `generated_private_key_path`
- `wordpress_private_ip`
- `wordpress_ssh_via_bastion_command`

## Repository Purpose

This repository builds a low-cost AWS WordPress lab stack for a GCP architect learning AWS concepts.

The design intentionally favors readability and concept translation over production completeness. It creates a three-layer AWS VPC:

- Public layer: internet-facing Application Load Balancer, bastion host, and NAT Gateway.
- Private application layer: one EC2 instance running WordPress.
- Data layer: one single-AZ RDS MariaDB instance.

It also creates an AWS Secrets Manager secret from database credentials supplied through Linux environment variables.

## Important Files

| Path | Purpose |
| --- | --- |
| `README.md` | Human quick start and cost/security notes. |
| `docs/architecture.md` | Architecture narrative, request flow, network layers, and secret handling. |
| `docs/gcp-to-aws.md` | Concept mapping for GCP architects. |
| `docs/implementation-plan.md` | Build plan and module responsibility summary. |
| `docs/codex-agent-guide.md` | This guide for Codex Agent CLI or future automation. |
| `versions.tf` | Terraform and provider version constraints. |
| `providers.tf` | AWS provider configuration and default tags. |
| `data.tf` | Region Availability Zone lookup. |
| `locals.tf` | Shared naming prefix and common tags. |
| `variables.tf` | Root input variable definitions and validation. |
| `main.tf` | Root module wiring. |
| `outputs.tf` | Root outputs, including the WordPress URL and secret ARN. |
| `ssh.tf` | Terraform-managed SSH key generation, local private key file, and EC2 key pair import. |
| `tfvars/lab.tfvar` | Non-secret lab defaults. Must be passed explicitly with `-var-file`. |
| `scripts/export-db-secrets.example.sh` | Template for local DB credential exports. |
| `modules/vpc` | VPC, subnets, internet gateway, route tables, NAT Gateway. |
| `modules/security` | Layered security groups. |
| `modules/bastion` | Public bastion EC2 instance and IAM profile. |
| `modules/database` | RDS subnet group and RDS MariaDB instance. |
| `modules/secrets` | AWS Secrets Manager secret and secret version. |
| `modules/compute` | EC2 instance, IAM role/profile, WordPress user data. |
| `modules/alb` | Application Load Balancer, target group, listener, target attachment. |

## Root Module Flow

The root module in `main.tf` wires child modules in this order:

1. `module.vpc`
2. `module.security`
3. `module.database`
4. `module.database_secret`
5. `module.compute`
6. `module.bastion`
7. `module.alb`

Terraform builds the dependency graph from references, so this is not just visual ordering. The real dependencies are:

- `security` depends on `vpc.vpc_id`.
- `database` depends on VPC data subnets and database security group.
- `database_secret` depends on `database.db_endpoint` because the secret stores the final RDS host.
- `compute` depends on the private subnet, WordPress security group, and RDS endpoint.
- `bastion` depends on the public subnet, bastion security group, and effective EC2 key pair.
- `alb` depends on public subnets, ALB security group, and the EC2 instance ID.

## Variable Loading

Terraform inputs come from three places:

1. Defaults in `variables.tf`.
2. Non-secret lab overrides in `tfvars/lab.tfvar`.
3. Secret environment variables exported by a local Linux shell script.

The lab command should look like:

```bash
source scripts/export-db-secrets.sh
terraform plan -var-file="tfvars/lab.tfvar"
terraform apply -var-file="tfvars/lab.tfvar"
```

The file is named `lab.tfvar`, not `lab.tfvars`, so Terraform will not auto-load it. Always pass it with `-var-file`.

## Secret Flow

Database credentials are intentionally not stored in `tfvars/lab.tfvar`.

The committed file is only a template:

```bash
scripts/export-db-secrets.example.sh
```

The user should copy it to a local ignored file:

```bash
cp scripts/export-db-secrets.example.sh scripts/export-db-secrets.sh
chmod 600 scripts/export-db-secrets.sh
vi scripts/export-db-secrets.sh
source scripts/export-db-secrets.sh
```

The real local script exports:

```bash
export TF_VAR_db_username="..."
export TF_VAR_db_password="..."
```

Terraform automatically maps those environment variables to root variables:

- `TF_VAR_db_username` -> `var.db_username`
- `TF_VAR_db_password` -> `var.db_password`

Both variables are required. There is no fallback username in Terraform defaults.

Those same variables are used in three places:

| Consumer | Path | Purpose |
| --- | --- | --- |
| RDS | `modules/database` | Creates the initial MariaDB username/password. |
| Secrets Manager | `modules/secrets` | Stores database connection details as a JSON secret. |
| EC2 user data | `modules/compute` | Writes WordPress `wp-config.php`. |

The Secrets Manager JSON payload is built in `modules/secrets/main.tf`:

```json
{
  "engine": "mariadb",
  "host": "<rds-endpoint>",
  "port": 3306,
  "dbname": "wordpress",
  "username": "<from TF_VAR_db_username>",
  "password": "<from TF_VAR_db_password>"
}
```

### Important Secret Caveat

Secrets Manager improves AWS-side secret storage, but Terraform still creates the secret version. That means sensitive values can exist in:

- Terraform state.
- Saved binary plan files.
- Rendered plan text files.
- EC2 user data in state.

The repository ignores common local artifacts:

- `.terraform/`
- `*.tfstate`
- `tfplan`
- `tfplan.txt`
- `scripts/export-db-secrets.sh`
 
If `create_ssh_key_pair` is enabled, the generated private key is written to `~/.ssh/` by default, not into the repository.

Do not remove these ignore rules unless the secret-handling model changes.

## Module Details

### `modules/vpc`

Creates:

- One VPC.
- Two public subnets.
- Two private application subnets.
- Two data subnets.
- One internet gateway.
- One public route table with `0.0.0.0/0` to the internet gateway.
- One private route table with optional `0.0.0.0/0` to a single NAT Gateway.
- One data route table with no internet default route.

The design uses two Availability Zones because:

- ALB requires at least two subnets in different AZs.
- RDS subnet groups should span at least two AZs.

Only one EC2 instance and one RDS instance are created.

### `modules/security`

Creates four security groups:

- ALB security group:
  - Inbound HTTP from `allowed_http_cidr_blocks`.
  - Outbound all traffic.
- WordPress security group:
  - Inbound HTTP only from the ALB security group.
  - Optional SSH only from the bastion security group.
  - Outbound all traffic.
- Bastion security group:
  - Optional SSH from `admin_cidr_blocks` when bastion access is enabled.
  - Outbound all traffic.
- Database security group:
  - Inbound TCP 3306 only from the WordPress security group.

Default lab HTTP exposure is `0.0.0.0/0`. For safer setup, restrict this to the user's public IP `/32`.

### `modules/database`

Creates:

- `aws_db_subnet_group`
- `aws_db_instance`

Current lab choices:

- Engine: MariaDB.
- Engine version: `10.11`.
- Instance class default: `db.t4g.micro`.
- Storage: 20 GB gp3 by default.
- `multi_az = false`.
- `publicly_accessible = false`.
- `backup_retention_period = 0`.
- `skip_final_snapshot = true`.

These choices reduce cost and simplify cleanup. They are not production-safe defaults.

### `modules/bastion`

Creates:

- EC2 IAM role.
- EC2 IAM instance profile.
- SSM managed instance policy attachment.
- One bastion EC2 instance in the first public subnet.

The bastion instance:

- Uses latest Amazon Linux 2023 x86_64 AMI.
- Receives a public IP.
- Uses the same EC2 key pair as the private instance so `ssh -J` works cleanly.
- Uses IMDSv2.
- Uses an encrypted gp3 root volume.

### `modules/secrets`

Creates:

- `aws_secretsmanager_secret`
- `aws_secretsmanager_secret_version`

The secret name is:

```text
<project>-<environment>/wordpress/database
```

For the default lab values this becomes:

```text
wordpress-lab-lab/wordpress/database
```

The `recovery_window_in_days` default is `0` so lab destroys can clean up without waiting. This is convenient for a lab and too aggressive for production.

### `modules/compute`

Creates:

- EC2 IAM role.
- EC2 IAM instance profile.
- SSM managed instance policy attachment.
- One EC2 instance in the first private application subnet.
- Eight random WordPress salts.

The EC2 instance:

- Uses latest Amazon Linux 2023 x86_64 AMI.
- Has no public IP.
- Uses IMDSv2.
- Uses encrypted gp3 root volume.
- Runs user data from `modules/compute/templates/wordpress-user-data.sh.tftpl`.
- Replaces the instance when rendered user data changes.

The user data installs Apache, PHP, a pinned WordPress release, and writes `wp-config.php`.

The WordPress DB password and generated salts are rendered using `jsonencode` in `modules/compute/main.tf`. This avoids breaking the PHP config when secrets contain quotes or special characters.

### `modules/alb`

Creates:

- Internet-facing Application Load Balancer.
- HTTP listener on port 80.
- Target group on port 80.
- Target group attachment for the EC2 instance.

There is no HTTPS listener yet. Adding ACM and HTTPS would be a good follow-up module improvement.

## Cost-Sensitive Resources

The main ongoing cost resources are:

- NAT Gateway.
- RDS instance.
- ALB.
- EC2 instance.
- EBS root volume.
- Secrets Manager secret.

This is a lab stack. Always remind the user to run:

```bash
terraform destroy -var-file="tfvars/lab.tfvar"
```

after use.

## Review Checklist for Future Agents

Before suggesting `terraform apply`, review:

- Is `allowed_http_cidr_blocks` still `0.0.0.0/0`?
- Is the user comfortable with NAT Gateway cost?
- Are `TF_VAR_db_username` and `TF_VAR_db_password` exported in the shell?
- Is `scripts/export-db-secrets.sh` ignored by git?
- Are `tfplan`, `tfplan.txt`, and state files ignored by git?
- Does the plan show `0 to destroy` unless the user expects destruction?
- Does RDS still show `publicly_accessible = false`?
- Does EC2 still show `associate_public_ip_address = false`?
- Does the data route table still avoid a default internet route?
- Does the database security group still allow 3306 only from the WordPress security group?

## Safe Modification Guidance

Prefer small module-scoped changes:

- Networking changes go in `modules/vpc`.
- Security group changes go in `modules/security`.
- Database engine, class, backups, and deletion behavior go in `modules/database`.
- Secret payload or retention behavior goes in `modules/secrets`.
- WordPress bootstrap and EC2 sizing go in `modules/compute`.
- Listener, target group, and load balancer behavior go in `modules/alb`.

Do not store real secrets in:

- `tfvars/lab.tfvar`
- `terraform.tfvars.example`
- Markdown docs
- Committed scripts

If adding a new secret, use either:

- A `TF_VAR_...` environment variable for lab use.
- A non-Terraform secret injection pattern for stronger production security.

## Known Limitations

This stack intentionally does not include:

- HTTPS.
- ACM certificate.
- Route 53 DNS.
- Auto Scaling.
- Multi-AZ RDS.
- RDS backups.
- WAF.
- CloudFront.
- VPC endpoints.
- Production secret rotation.
- Immutable WordPress image build.

These are good future exercises once the basic AWS-to-GCP concept translation is understood.
