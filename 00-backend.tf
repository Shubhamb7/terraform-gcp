terraform {
  # bucket and prefix are set per environment: terraform init -backend-config=<env>.tfbackend
  backend "gcs" {}
}

# Holds Terraform state, so it must exist before the backend above can be used.
# dev manages the bucket it shares with qa; prod manages its own.
resource "google_storage_bucket" "tfstate" {
  count = var.manage_state_bucket ? 1 : 0

  name     = var.state_bucket_name
  location = "us-central1"

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  # Refuse to delete the bucket while it still contains objects.
  force_destroy = false

  versioning {
    enabled = true
  }

  # Make Terraform reject any plan that would destroy the bucket.
  lifecycle {
    prevent_destroy = true
  }
}
