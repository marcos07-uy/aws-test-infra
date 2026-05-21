# GCP to AWS Mapping

This stack is intentionally described in terms familiar to a GCP architect.

## Networking

| GCP concept | AWS concept | Notes |
| --- | --- | --- |
| VPC network | VPC | Both provide a private software-defined network boundary. AWS VPCs are regional. |
| Subnet | Subnet | In GCP, subnets are regional. In AWS, each subnet belongs to exactly one Availability Zone. |
| Firewall rule | Security group and network ACL | Security groups are stateful and attached to resources. Network ACLs are stateless and attached to subnets. This stack uses security groups. |
| Cloud NAT | NAT Gateway | Allows private resources to initiate outbound internet connections without receiving inbound internet traffic. |
| External HTTP(S) Load Balancer | Application Load Balancer | ALB operates at layer 7 and routes HTTP/HTTPS traffic to targets. |
| Bastion VM or IAP tunnel entry point | Bastion EC2 instance in public subnet | This stack uses a traditional bastion host rather than an AWS-managed equivalent to GCP IAP TCP forwarding. |
| Internal-only VM | EC2 instance in private subnet | The WordPress server has no public IP and receives traffic only from the ALB. |

## Compute

| GCP concept | AWS concept | Notes |
| --- | --- | --- |
| Compute Engine VM | EC2 instance | The WordPress application runs on one EC2 instance. |
| Bastion host VM | Bastion EC2 instance | Provides the SSH jump point into the private application subnet. |
| Instance metadata startup script | EC2 user data | Used here to install Apache, PHP, and WordPress. |
| Service account | IAM role attached by instance profile | The EC2 instance gets permissions through an IAM role, not static credentials. |
| Managed instance group | Auto Scaling group | Not used in this lab to keep cost and complexity low. |

## Data

| GCP concept | AWS concept | Notes |
| --- | --- | --- |
| Cloud SQL for MySQL | RDS MariaDB/MySQL | This stack uses MariaDB because WordPress supports it and small RDS classes are available. |
| Private IP Cloud SQL | RDS in private subnets | The database is reachable only from the private application layer. |
| Authorized networks | Security group source rules | The database security group allows port 3306 only from the WordPress EC2 security group. |

## Identity and Access

| GCP concept | AWS concept | Notes |
| --- | --- | --- |
| IAM role bindings | IAM policies and role attachments | AWS grants permissions to IAM roles through policy documents. |
| VM service account scopes | EC2 instance profile | The instance profile exposes the IAM role to the EC2 instance. |

## Mental Model Shift

The biggest networking difference is subnet scope:

- In GCP, a subnet spans a region.
- In AWS, a subnet lives in one Availability Zone.

That means an AWS design often has multiple subnets for the same logical tier. In this lab, the public layer has two public subnets because the ALB requires two Availability Zones. The private and data layers also have two subnets to keep the network pattern clear and to satisfy RDS subnet group expectations, even though only one EC2 instance and one RDS instance are created.

For administrative access, the repo uses a bastion instance in the public layer. A GCP architect can think of this as the more traditional VM-jump-host pattern rather than Google Cloud IAP TCP forwarding.

## Layered Stack Translation

| Layer | GCP framing | AWS implementation |
| --- | --- | --- |
| Public | External load balancer frontend and jump host | Public subnets, internet gateway, ALB, bastion EC2 instance |
| Private app | Internal VM backend | Private subnets, EC2 WordPress instance reachable by ALB and bastion |
| Data | Cloud SQL private IP | Data subnets, RDS MariaDB |
