# Implementation Plan

## Goals

Build a small WordPress web application stack in AWS using Terraform modules that are easy to read, reuse, and extend. The design should help a GCP architect understand AWS by showing the equivalent AWS services and networking concepts.

## Work Plan

1. Document the target architecture.
2. Document GCP-to-AWS concept mappings.
3. Create a reusable Terraform project layout.
4. Implement the three-layer VPC:
   - Public layer for internet-facing entry points.
   - Private application layer for compute.
   - Data layer for databases.
5. Implement least-privilege security groups between layers.
6. Implement a public bastion host for SSH jump access into private instances.
7. Implement a single EC2 WordPress instance behind an ALB.
8. Implement a single-AZ RDS MariaDB database in isolated data subnets.
9. Create an AWS Secrets Manager secret from environment-provided database credentials.
10. Add examples, outputs, and validation-friendly variables.

## Cost Decisions

This lab optimizes for learning and low monthly cost rather than production resiliency.

| Area | Production default | Lab choice |
| --- | --- | --- |
| Compute | Auto Scaling group across multiple AZs | One EC2 instance |
| Database | Multi-AZ RDS, backups, deletion protection | Single-AZ RDS, small instance |
| NAT | NAT Gateway per AZ | One NAT Gateway |
| TLS | ACM certificate and HTTPS listener | Optional, HTTP default |
| Bastion/admin | SSM Session Manager with VPC endpoints or hardened bastion | Bastion EC2 instance with admin CIDR allowlist |

## Important AWS Constraints

AWS has a few managed-service requirements that affect even small lab stacks:

- Application Load Balancers require at least two subnets in different Availability Zones.
- RDS subnet groups should include subnets in at least two Availability Zones.
- A private EC2 instance needs some outbound path to install packages during bootstrap. This stack uses one NAT Gateway by default because it is straightforward and reliable for learning.

## Terraform Layout

```text
.
|-- docs/
|-- modules/
|   |-- alb/
|   |-- bastion/
|   |-- compute/
|   |-- database/
|   |-- secrets/
|   |-- security/
|   `-- vpc/
|-- main.tf
|-- ssh.tf
|-- variables.tf
|-- outputs.tf
|-- providers.tf
|-- versions.tf
|-- terraform.tfvars.example
`-- tfvars/
```

## Module Responsibilities

| Module | Responsibility |
| --- | --- |
| `vpc` | VPC, subnets, internet gateway, route tables, optional NAT Gateway |
| `security` | Security groups and layer-to-layer access rules |
| `bastion` | Public SSH jump host and IAM profile |
| `database` | RDS subnet group and MariaDB instance |
| `secrets` | Secrets Manager database credentials secret |
| `compute` | EC2 instance, IAM profile, WordPress bootstrap |
| `alb` | Application Load Balancer, target group, listener, EC2 attachment |

## Validation Approach

Before applying in AWS:

1. Run `terraform fmt -recursive`.
2. Run `terraform validate`.
3. Run `terraform plan`.
4. Review the plan for cost-sensitive resources, especially RDS and NAT Gateway.
