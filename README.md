# AWS WordPress Lab Stack

This repository contains a low-cost, modular Terraform stack for running WordPress on AWS. It is designed as a learning bridge for a GCP architect, so the documentation calls out how common GCP concepts translate into AWS.

The stack creates:

- A custom VPC with public, private application, and data subnet layers.
- An internet-facing Application Load Balancer in the public layer.
- A bastion host in the public layer for SSH jump access into private instances.
- A single EC2 instance running WordPress in the private layer.
- A single-AZ RDS MariaDB database in the data layer.
- An AWS Secrets Manager secret populated from environment-provided database credentials.
- Security groups that only allow the traffic paths required by the application.
- A single NAT Gateway by default so the private WordPress instance can install packages during bootstrap.
- A pinned WordPress application version so bootstrap behavior is reproducible across applies.

For the design narrative, start with:

- [Architecture](docs/architecture.md)
- [GCP to AWS Mapping](docs/gcp-to-aws.md)
- [Implementation Plan](docs/implementation-plan.md)
- [Codex Agent Guide](docs/codex-agent-guide.md)

## Cost Posture

This is a home lab stack, not a production reference architecture. It intentionally avoids high availability at the compute and database layers:

- One EC2 instance.
- One RDS database instance with `multi_az = false`.
- One NAT Gateway.
- Small instance classes by default.

AWS ALB and RDS subnet groups still require subnets in at least two Availability Zones, so the network module creates two subnets per layer. Only one private subnet hosts the WordPress EC2 instance.

## Quick Start

1. Review `tfvars/lab.tfvar` for the built-in lab profile. If you want a separate custom root var file, you can also copy:

   ```powershell
   Copy-Item terraform.tfvars.example terraform.tfvars
   ```

2. Edit `tfvars/lab.tfvar` and set at least:

   - `admin_cidr_blocks`

3. Export database credentials for the current shell session:

   ```bash
   cp scripts/export-db-secrets.example.sh scripts/export-db-secrets.sh
   chmod 600 scripts/export-db-secrets.sh
   vi scripts/export-db-secrets.sh
   source scripts/export-db-secrets.sh
   ```

   Terraform automatically reads `TF_VAR_db_username` and `TF_VAR_db_password`
   from the environment. Both values are required and are applied consistently to
   RDS, the rendered WordPress configuration, and the AWS Secrets Manager JSON
   secret used for lab inspection.

4. Initialize and review:

   ```powershell
   terraform init
   terraform fmt -recursive
   terraform validate
   terraform plan -var-file="tfvars/lab.tfvar"
   ```

5. Apply when ready:

   ```powershell
   terraform apply -var-file="tfvars/lab.tfvar"
   ```

6. Open the `wordpress_url` output in a browser.

## Security Notes

- The EC2 instance does not receive inbound traffic from the internet. HTTP traffic reaches it only through the ALB security group.
- SSH access into the private subnet goes through the bastion host. The WordPress EC2 instance does not accept SSH directly from the internet.
- Terraform can generate an EC2 key pair, register it in AWS, and write the private key to your local `~/.ssh/` directory during apply.
- The database only accepts MySQL/MariaDB traffic from the WordPress EC2 security group.
- Database username and password are read from `TF_VAR_db_username` and `TF_VAR_db_password`.
- Terraform creates an AWS Secrets Manager secret with those database credentials.
- The generated WordPress configuration and Secrets Manager secret version both use Terraform-provided database credentials, so treat Terraform state and plan files as sensitive.

## SSH Access

This stack uses a bastion host in a public subnet as the SSH jump point for private instances.

To use the default lab bastion flow, set your public IP in `admin_cidr_blocks`. The lab tfvars already enable:

- `enable_bastion = true`
- `create_ssh_key_pair = true`

Terraform will:

- Generate a 4096-bit RSA key pair.
- Import the public key into EC2.
- Write the private key to `~/.ssh/<project>-<environment>-ssh.pem` by default, or to `ssh_private_key_path` if you set one.
- Attach that key pair to both the bastion host and the private WordPress instance.

Example variables:

```hcl
admin_cidr_blocks = ["203.0.113.10/32"]
```

After apply, use the `wordpress_ssh_via_bastion_command` output, or the equivalent pattern:

```bash
ssh -i ~/.ssh/wordpress-lab-lab-ssh.pem -J ec2-user@<bastion-public-dns> ec2-user@<wordpress-private-ip>
```

The bastion host also keeps SSM access via the standard AmazonSSM managed policy.

## Cleanup

To avoid ongoing lab costs:

```powershell
terraform destroy -var-file="tfvars/lab.tfvar"
```
