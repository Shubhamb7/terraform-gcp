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

## Running Terraform locally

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

## Branches and CI/CD

Each environment has its own branch. GitHub Actions uses the `.tfvars` and `.tfbackend` files that match the branch name.

| Event | What runs |
|---|---|
| Push to a feature branch | Plan against dev |
| Merge to `dev` | Apply to dev |
| Pull request into `qa` or `prod` | Plan against that environment |
| Merge to `qa` or `prod` | Apply to that environment |

Changes move in one direction:

```
feature branch → dev → qa → prod
```

Every branch contains the variable files for all environments. Edit `qa.tfvars` or `prod.tfvars` on a feature branch like any other file, and the change takes effect when it reaches that environment's branch. Don't delete the other environments' files from a branch, because the deletion would carry over at the next merge.

Merging applies the change straight away unless the environment has an approval rule. Add one for prod in the GitHub repo under **Settings → Environments → prod → Required reviewers**, if your GitHub plan supports it.

### Login setup

The workflows log in to GCP without a stored key. A project admin sets this up once per project, after its state bucket exists and before the first run:

```bash
./scripts/setup-github-oidc.sh nonprod   # dev and qa
./scripts/setup-github-oidc.sh prod
```

For prod, also add the project number the script prints to `.github/actions/terraform-init/action.yml`.

The `terraform-plan` account is read-only. The `terraform-apply` account only works from the project's environment branches, and can change only networks and the state bucket. Grant it more roles in the script when you add other kinds of resources.

### Provider updates

After changing the provider version, update the lock file for both macOS and the Linux runners, then commit it:

```bash
terraform providers lock -platform=linux_amd64 -platform=darwin_arm64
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

5. Complete the [login setup](#login-setup) for prod, then create the `prod` branch.

## State buckets

- dev manages the bucket it shares with qa, and prod manages its own. Set `manage_state_bucket = true` in only one environment per bucket.
- The buckets have `prevent_destroy` set, so a full `terraform destroy` fails in dev and prod.
- State is locked automatically while Terraform runs. If a crashed run leaves a lock behind, make sure nothing else is running, then use `terraform force-unlock <LOCK_ID>`.
