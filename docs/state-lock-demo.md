# State Lock Demo Guide

This guide demonstrates Terraform state locking with Amazon S3 and Amazon DynamoDB using two concurrent PowerShell sessions.

## Prerequisites

- `bootstrap/` has been applied.
- `backend.hcl` and `terraform.tfvars` exist in the repository root.
- `terraform init "-backend-config=backend.hcl"` has been run.
- Workspace `dev` exists (`terraform workspace new dev` or `terraform workspace select dev`).

## Steps

1. Open **two PowerShell windows** (`Window 1` and `Window 2`) in the repository root.
2. In **both** windows, ensure the `dev` workspace is selected:
   ```powershell
   terraform workspace select dev
   ```
3. In **Window 1**, create a plan and start applying it:
   ```powershell
   terraform plan "-var-file=envs/dev.tfvars" "-out=dev.tfplan"
   terraform apply dev.tfplan
   ```
4. Wait until Window 1 reaches `module.database.aws_db_instance.this: Creating...` (RDS creation takes several minutes, leaving the DynamoDB lock active).
5. While Window 1 is still creating RDS, run `terraform apply` (or `terraform plan`) in **Window 2**:
   ```powershell
   terraform apply "-var-file=envs/dev.tfvars"
   ```

## Expected Error Text

Window 2 fails immediately when attempting to acquire the DynamoDB lock and prints output similar to:

```text
╷
│ Error: Error acquiring the state lock
│
│ Error message: ConditionalCheckFailedException: The conditional request failed
│ Lock Info:
│   ID:        <lock-uuid>
│   Path:      <state_bucket_name>/env:/dev/uc02/terraform.tfstate
│   Operation: OperationTypeApply
│   Who:       <user>@<hostname>
│   Version:   1.x.x
│   Created:   YYYY-MM-DD HH:MM:SS.ssssss +0000 UTC
│   Info:
╵
```

Once Window 1 finishes, Terraform automatically releases the lock item from DynamoDB.

## Screenshot Checklist

- [ ] AWS Console S3 bucket showing **Bucket Versioning: Enabled**.
- [ ] AWS Console DynamoDB `uc02-terraform-locks` table (Items view while lock is held or table overview).
- [ ] PowerShell **Window 1** actively running `terraform apply` (creating RDS).
- [ ] PowerShell **Window 2** showing `Error: Error acquiring the state lock` with Lock ID and Lock Info.
- [ ] PowerShell **Window 1** finishing with `Apply complete!`.

## Operational Rule

Never run `terraform force-unlock` unless the operator explicitly confirms and types the confirmation command to break a genuinely orphaned lock.
