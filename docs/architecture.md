# Architecture

## Overview

This repository builds a simple WordPress web application stack in AWS. The stack uses a three-layer VPC design:

1. Public layer: internet-facing resources such as the Application Load Balancer.
2. Private application layer: EC2 resources that should not have direct inbound internet access.
3. Data layer: database resources that should only be reachable from the private application layer.

The design is intentionally small for a home lab. It demonstrates common AWS patterns without adding production-grade redundancy, autoscaling, or complex operational services.

## Request Flow

```mermaid
flowchart LR
    User["Browser user"] --> Internet["Internet"]
    Internet --> ALB["Application Load Balancer\nPublic subnets"]
    ALB --> EC2["WordPress EC2 instance\nPrivate app subnet"]
    EC2 --> RDS["RDS MariaDB\nData subnets"]
    Admin["Admin SSH user"] --> Bastion["Bastion host\nPublic subnet"]
    Bastion --> EC2
```

## Network Layers

### Public Layer

The public layer contains subnets with a route to the internet gateway. Resources in this layer can receive internet-routable traffic when they have a public IP or are managed services with public endpoints.

In this stack, the public layer hosts:

- Application Load Balancer.
- Bastion host for SSH jump access.
- NAT Gateway for outbound internet access from private resources.

The ALB security group allows inbound HTTP from the configured allowed CIDR blocks. By default, this is `0.0.0.0/0` for a public lab website.

### Private Application Layer

The private application layer contains application compute resources. Subnets in this layer do not route directly to the internet gateway. They route outbound internet traffic through the NAT Gateway so the EC2 instance can install and update packages.

In this stack, the private layer hosts:

- One EC2 instance running Apache, PHP, and WordPress.

Inbound traffic to the EC2 instance is allowed only from:

- The ALB security group on HTTP port 80.
- The bastion host security group on SSH port 22 when bastion access is enabled.

### Data Layer

The data layer contains database subnets. Database resources have no public accessibility and are reachable only from trusted application resources.

In this stack, the data layer hosts:

- One single-AZ RDS MariaDB instance.
- One AWS Secrets Manager secret containing database connection details and credentials.

The RDS security group allows port 3306 only from the WordPress EC2 security group.

## Availability Zones

The VPC module creates two subnets per layer across two Availability Zones. This is partly because AWS managed services expect multiple subnets:

- ALB requires at least two subnets in different Availability Zones.
- RDS subnet groups should include subnets in at least two Availability Zones.

The workload itself is deliberately not redundant:

- One EC2 instance.
- One RDS instance.
- One NAT Gateway.

## CIDR Plan

The default CIDR plan is simple and readable:

| Layer | CIDRs |
| --- | --- |
| VPC | `10.40.0.0/16` |
| Public | `10.40.0.0/24`, `10.40.1.0/24` |
| Private application | `10.40.10.0/24`, `10.40.11.0/24` |
| Data | `10.40.20.0/24`, `10.40.21.0/24` |

## Security Model

Security groups express the intended traffic flow:

```mermaid
flowchart TD
    ALBSG["ALB security group\nInbound HTTP from web CIDRs"]
    BastionSG["Bastion security group\nInbound SSH from admin CIDRs"]
    AppSG["WordPress security group\nInbound HTTP from ALB"]
    DbSG["Database security group\nInbound 3306 from WordPress"]

    ALBSG --> AppSG
    BastionSG --> AppSG
    AppSG --> DbSG
```

This mirrors a GCP design where firewall rules allow:

- Public internet to the load balancer frontend.
- Admin networks to the bastion VM.
- Load balancer health checks and proxy traffic to the backend VM.
- Bastion VM SSH to the backend VM.
- Backend VM traffic to Cloud SQL private IP.

## WordPress Bootstrap

The EC2 instance uses user data to:

1. Install Apache, PHP, and required WordPress PHP extensions.
2. Download a pinned WordPress release.
3. Create `wp-config.php` using the RDS endpoint and database credentials.
4. Start and enable PHP-FPM and Apache.

The instance is configured to be replaced when the rendered user data changes. That keeps the on-host `wp-config.php` aligned with Terraform when the database username, password, endpoint, or generated salts change.

This keeps the lab self-contained. In a production environment, a custom AMI, immutable deployment pipeline, or containerized application would be cleaner.

## Secrets

Database username and password are not stored in tfvars files. Instead, the Linux helper script exports:

- `TF_VAR_db_username`
- `TF_VAR_db_password`

Terraform reads those environment variables and creates an AWS Secrets Manager secret containing:

- engine
- host
- port
- database name
- username
- password

This is useful for learning AWS secret patterns, but it does not remove the need to protect Terraform state. Because Terraform creates the secret version, the sensitive values can still exist in state and saved plan files.

Those same environment-provided values are also used to initialize RDS and render the WordPress configuration on the EC2 instance, so the database username and password stay consistent across the stack.

## Production Improvements Not Included

The following are intentionally left out to keep the lab small:

- HTTPS listener and ACM certificate.
- Auto Scaling group.
- Multi-AZ database.
- RDS deletion protection.
- WAF.
- CloudFront.
- Centralized logging.
- Private VPC endpoints.
- Secret rotation.

These are natural follow-up modules once the AWS basics are comfortable.
