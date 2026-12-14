# uc02-terraform-modules

Reusable AWS Terraform modules (`network`, `compute`, `database`) implementing a three-tier infrastructure stack in `ap-south-1` with S3 remote state, DynamoDB state locking, workspace-isolated environments (`dev`, `test`, `prod`), and IAM role assumption.

## 1. Overview and Problem Statement

When multiple engineers run Terraform using local `terraform.tfstate` files on their laptops, state drifts quickly: one engineer overwrites or destroys infrastructure created by another, and concurrent runs corrupt shared resources.

This project solves that problem by:
- Storing Terraform state centrally in an encrypted, versioned, TLS-only Amazon S3 bucket.
- Enforcing distributed state locks with Amazon DynamoDB so two runs cannot mutate the same workspace state simultaneously.
- Separating `dev`, `test`, and `prod` using Terraform workspaces backed by environment-specific `envs/*.tfvars` files and identical reusable modules.
- Executing all root deployments through an assumed IAM role (`uc02-terraform-deploy`) rather than long-lived root credentials.

## 2. Architecture

![UC02 Architecture Diagram](docs/architecture-diagram.jpg)

```mermaid
flowchart TD
    Operator["Engineer / PowerShell CLI"] -->|"sts:AssumeRole"| IAMRole["IAM Role (uc02-terraform-deploy)"]
    Operator -->|"Init & State Ops"| TF["Terraform CLI (>= 1.6.0)"]
    TF -->|"Assume Role"| IAMRole
    TF -->|"Remote State (Encrypted, Versioned, TLS-Only)"| S3["Amazon S3 State Bucket"]
    TF -->|"State Lock (LockID)"| DDB["Amazon DynamoDB Lock Table"]

    IAMRole -->|"Provision in ap-south-1"| VPC["VPC (uc02-env-vpc)"]
    subgraph VPC ["VPC (ap-south-1)"]
        IGW["Internet Gateway"]
        subgraph PubSubnets ["Public Subnets (2 AZs)"]
            EC2["EC2 Web Tier (AL2023 + Nginx, Port 80)"]
        end
        subgraph PrivSubnets ["Private Subnets (2 AZs, No NAT)"]
            RDS["RDS MySQL 8.0 (Port 3306, Encrypted)"]
        end
        IGW --> PubSubnets
        EC2 -->|"MySQL 3306 via Web SG"| RDS
    end
    RDS -.->|"Managed Master Password"| SM["AWS Secrets Manager (rds!*)"]
```

## 3. Folder Structure

```text
uc02-terraform-modules/
├── .gitignore
├── README.md
├── backend.hcl.example
├── main.tf
├── outputs.tf
├── providers.tf
├── terraform.tfvars.example
├── variables.tf
├── versions.tf
├── bootstrap/
│   ├── main.tf
│   ├── outputs.tf
│   ├── providers.tf
│   ├── terraform.tfvars.example
│   ├── variables.tf
│   └── versions.tf
├── docs/
│   └── state-lock-demo.md
├── envs/
│   ├── dev.tfvars
│   ├── prod.tfvars
│   └── test.tfvars
└── modules/
    ├── compute/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── database/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    └── network/
        ├── main.tf
        ├── outputs.tf
        └── variables.tf
```

## 4. Modules

| Module | Source | Resources Created |
| :--- | :--- | :--- |
| `network` | `./modules/network` | VPC with DNS support/hostnames, Internet Gateway, 2 public subnets across AZs (`map_public_ip_on_launch = true`), 2 private subnets across AZs, public route table with `0.0.0.0/0` to IGW, private route table with no internet route (no NAT Gateway), and subnet route table associations. |
| `compute` | `./modules/compute` | SSM parameter lookup for latest Amazon Linux 2023 x86_64 AMI, web security group allowing HTTP `80` from `0.0.0.0/0` and all egress, and EC2 instance running `nginx` serving a page with the environment `name`. |
| `database` | `./modules/database` | DB subnet group across private subnets, database security group allowing MySQL `3306` only from the compute security group, and encrypted RDS MySQL `8.0` instance with `publicly_accessible = false` and AWS-managed master password (`manage_master_user_password = true`). |

## 5. Environments

The root module deploys three isolated environments using Terraform workspaces (`dev`, `test`, `prod`) and committed `envs/*.tfvars` files:

| Setting | `dev` (`envs/dev.tfvars`) | `test` (`envs/test.tfvars`) | `prod` (`envs/prod.tfvars`) |
| :--- | :--- | :--- | :--- |
| `vpc_cidr` | `10.10.0.0/16` | `10.20.0.0/16` | `10.30.0.0/16` |
| `public_subnet_cidrs` | `10.10.1.0/24`, `10.10.2.0/24` | `10.20.1.0/24`, `10.20.2.0/24` | `10.30.1.0/24`, `10.30.2.0/24` |
| `private_subnet_cidrs` | `10.10.11.0/24`, `10.10.12.0/24` | `10.20.11.0/24`, `10.20.12.0/24` | `10.30.11.0/24`, `10.30.12.0/24` |
| `instance_type` | `t3.micro` | `t3.micro` | `t3.small` |
| `db_instance_class` | `db.t3.micro` | `db.t3.micro` | `db.t3.micro` |
| `db_allocated_storage` | `20` | `20` | `20` |
| `db_multi_az` | `false` | `false` | `true` |
| `deletion_protection` | `false` | `false` | `true` |

`main.tf` includes a `check "workspace_matches_environment"` block asserting `terraform.workspace == var.environment`. If you select the wrong workspace for a `.tfvars` file (for example, workspace `dev` with `-var-file=envs/prod.tfvars`), Terraform warns immediately and tells you to switch to the matching workspace.

## 6. Remote State and Locking Explained

- **Remote State (S3):** Instead of saving `terraform.tfstate` on your local disk, Terraform saves each workspace's state file inside the shared S3 bucket (`env:/<workspace>/uc02/terraform.tfstate`). Every update creates a new object version in S3 so prior states can be inspected or recovered if needed.
- **State Locking (DynamoDB):** Before modifying infrastructure, Terraform writes a temporary lock item (`LockID`) to DynamoDB. While that lock exists, any second engineer running `terraform apply` or `terraform plan` (with lock) against the same workspace is blocked with a lock error until the first run finishes and releases the lock.

## 7. Setup

1. **Install prerequisites:**
   - Install Terraform `>= 1.6.0` and AWS CLI v2.
   - Configure your IAM user credentials locally (`aws configure`) for `ap-south-1`.
2. **Prepare bootstrap variables:**
   - Copy `bootstrap/terraform.tfvars.example` to `bootstrap/terraform.tfvars` (gitignored).
   - Set `state_bucket_name` (globally unique) and `admin_principal_arn` (your IAM user ARN).
3. **Run bootstrap (local state, run once):**
   ```powershell
   cd bootstrap
   terraform init
   terraform apply
   cd ..
   ```
4. **Configure root backend and variables:**
   - Copy `backend.hcl.example` to `backend.hcl` (gitignored) and populate `bucket` and `role_arn` from bootstrap outputs.
   - Copy `terraform.tfvars.example` to `terraform.tfvars` (gitignored) and populate `deploy_role_arn` from bootstrap outputs.

## 8. Daily Commands per Environment (Windows PowerShell)

Initialize the root configuration once (or after backend/module changes):

```powershell
terraform init "-backend-config=backend.hcl"
```

### `dev` environment

```powershell
terraform workspace new dev
terraform workspace select dev
terraform plan "-var-file=envs/dev.tfvars" "-out=dev.tfplan"
terraform apply dev.tfplan
terraform destroy "-var-file=envs/dev.tfvars"
```

### `test` environment

```powershell
terraform workspace new test
terraform workspace select test
terraform plan "-var-file=envs/test.tfvars" "-out=test.tfplan"
terraform apply test.tfplan
terraform destroy "-var-file=envs/test.tfvars"
```

### `prod` environment

```powershell
terraform workspace new prod
terraform workspace select prod
terraform plan "-var-file=envs/prod.tfvars" "-out=prod.tfplan"
terraform apply prod.tfplan
terraform destroy "-var-file=envs/prod.tfvars"
```

## 9. AWS Well-Architected Mapping

| Pillar | Implementation in `uc02-terraform-modules` |
| :--- | :--- |
| **Operational Excellence** | Infrastructure defined declaratively in modular HCL; shared remote state and DynamoDB locking prevent conflicting edits; `check` block prevents workspace/tfvars mismatches. |
| **Security** | Root credentials never used; Terraform assumes `uc02-terraform-deploy` IAM role; S3 state is encrypted (AES256), private, and TLS-only; RDS is in private subnets with security group chaining and Secrets Manager-managed passwords. |
| **Reliability** | Multi-AZ subnet layout in every environment; S3 bucket versioning protects state history; `prod` enables `multi_az = true` and `deletion_protection = true` on RDS. |
| **Performance Efficiency** | Latest Amazon Linux 2023 AMI resolved dynamically via SSM Parameter Store; environment-specific compute sizing (`t3.micro` for non-prod, `t3.small` for `prod`). |
| **Cost Optimization** | NAT Gateway intentionally omitted (private subnets have no outbound internet route); `t3.micro`/`db.t3.micro` defaults for `dev`/`test`; easy `terraform destroy` teardown after demos. |
| **Sustainability** | Right-sized compute and database tiers per environment with single-AZ non-prod deployments and ephemeral environments destroyed when not in use. |

## 10. Security Notes

- **IAM Role Assumption:** Root Terraform runs assume `uc02-terraform-deploy` (`max_session_duration = 3600`), whose trust policy permits only `admin_principal_arn`. No root keys or static IAM access keys are stored in code.
- **State Bucket Hardening:** The S3 state bucket blocks all public access (`block_public_acls`, `block_public_policy`, `ignore_public_acls`, `restrict_public_buckets`), enforces AES256 server-side encryption, enables versioning, sets `force_destroy = false`, and attaches a bucket policy denying any `s3:*` request where `aws:SecureTransport` is `false`.
- **Database Credentials:** `manage_master_user_password = true` instructs RDS to generate and rotate the master password in AWS Secrets Manager (`secret:rds!*`), keeping plaintext database passwords out of Terraform state and variables.
- **Documented IAM Exceptions:**
  - `ec2:*` is permitted on `*` only when `aws:RequestedRegion = ap-south-1` because VPC, subnet, route table, security group, and EC2 provisioning require broad `ec2:Describe*` and resource lifecycle actions.
  - `rds:*` is scoped to `arn:aws:rds:ap-south-1:<account>:*` via data sources.
  - `secretsmanager` actions are scoped to `arn:aws:secretsmanager:ap-south-1:<account>:secret:rds!*`.
  - `iam:CreateServiceLinkedRole` is conditioned on `iam:AWSServiceName = rds.amazonaws.com`.
  - `ssm:GetParameter` is scoped to `arn:aws:ssm:ap-south-1::parameter/aws/service/ami-amazon-linux-latest/*` so the compute module can resolve the Amazon Linux 2023 AMI.
  - `kms` encryption/grant actions are conditioned on `kms:ViaService` for `rds.ap-south-1.amazonaws.com` and `secretsmanager.ap-south-1.amazonaws.com` so RDS storage encryption and Secrets Manager managed passwords work with AWS-managed KMS keys.

## 11. Cost Notes

- **No NAT Gateway:** The private route table intentionally has no NAT Gateway or internet route, avoiding hourly NAT Gateway and data-processing charges while keeping RDS isolated.
- **Demo Teardown:** EC2 and RDS instances incur hourly charges while running; destroy `dev` and `test` environments immediately after testing/demos.
- **Production Multi-AZ:** `envs/prod.tfvars` sets `db_multi_az = true` and `instance_type = "t3.small"`, which roughly doubles RDS cost compared to single-AZ `dev`/`test`.

## 12. Cleanup Steps

1. Destroy each deployed root workspace:
   ```powershell
   terraform workspace select dev
   terraform destroy "-var-file=envs/dev.tfvars"

   terraform workspace select test
   terraform destroy "-var-file=envs/test.tfvars"
   ```
   (For `prod`, disable deletion protection or update `deletion_protection` before destroying if you intend to tear it down.)
2. Empty S3 state object versions if you plan to retire the bootstrap stack (`aws_s3_bucket.state` has `force_destroy = false` to prevent accidental state loss), then run:
   ```powershell
   cd bootstrap
   terraform destroy
   cd ..
   ```
