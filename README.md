# terraform-gcp

Terraform configuration for a VPC and subnet on Google Cloud, with separate state for dev, qa and prod.

## Environments

| Environment | GCP project | Values | Backend config | State location |
|---|---|---|---|---|
| dev | `home-nonprod` | `dev.tfvars` | `dev.tfbackend` | `gs://home-nonprod-tfstate/terraform-gcp/dev/` |
| qa | `home-nonprod` | `qa.tfvars` | `qa.tfbackend` | `gs://home-nonprod-tfstate/terraform-gcp/qa/` |
| prod | `home-prod` | `prod.tfvars` | `prod.tfbackend` | `gs://home-prod-tfstate/terraform-gcp/prod/` |

## Prerequisites

- Terraform 1.10.x (1.10.4 or later)
- The [gcloud CLI](https://cloud.google.com/sdk/docs/install)
- Access to the GCP project and its state bucket

Log in with the credentials Terraform uses:

```bash
gcloud auth application-default login
```

## Usage

Run `init` whenever you switch environments, and always use the `.tfbackend` and `.tfvars` files for the **same** environment. Mixing them can make Terraform plan to replace another environment's resources.

### dev

```bash
terraform init -reconfigure -backend-config=dev.tfbackend
terraform plan -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars
```

### qa

```bash
terraform init -reconfigure -backend-config=qa.tfbackend
terraform plan -var-file=qa.tfvars
terraform apply -var-file=qa.tfvars
```

### prod

Complete the [first-time setup](#first-time-setup-for-prod) before using these commands.

```bash
terraform init -reconfigure -backend-config=prod.tfbackend
terraform plan -var-file=prod.tfvars
terraform apply -var-file=prod.tfvars
```

### Check which environment is active

```bash
grep '"prefix"' .terraform/terraform.tfstate
```

## First-time setup for prod

The state bucket must exist before Terraform can store state in it, so the first run uses local state. The project must already exist with billing enabled.

1. Comment out `backend "gcs" {}` in `00-backend.tf`.
2. Create the bucket:

   ```bash
   terraform init -reconfigure
   terraform apply -var-file=prod.tfvars -target='google_storage_bucket.tfstate[0]'
   ```

3. Uncomment `backend "gcs" {}`.
4. Move the state into the bucket, answering `yes` when asked to copy it:

   ```bash
   terraform init -migrate-state -backend-config=prod.tfbackend
   ```

## State buckets

- dev manages the bucket it shares with qa, and prod manages its own. Set `manage_state_bucket = true` in only one environment per bucket.
- The buckets have `prevent_destroy` set, so a full `terraform destroy` fails in dev and prod.
- State is locked automatically while Terraform runs. If a crashed run leaves a lock behind, make sure nothing else is running, then use `terraform force-unlock <LOCK_ID>`.
