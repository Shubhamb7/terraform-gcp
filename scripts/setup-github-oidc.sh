#!/usr/bin/env bash
# One-time setup: lets this repo's GitHub Actions log in to GCP without a stored key.
# Run it once per GCP project. Safe to run again.
#
# Usage: ./scripts/setup-github-oidc.sh nonprod|prod
#
#   terraform-plan:  read-only, usable from any branch of the repo
#   terraform-apply: can change networks, firewall rules and state, usable only from that project's
#                    environment branches (dev and qa, or prod)
set -euo pipefail

case "${1:-}" in
  nonprod) PROJECT=home-nonprod APPLY_BRANCHES="dev qa" ;;
  prod)    PROJECT=home-prod    APPLY_BRANCHES="prod" ;;
  *) echo "Usage: $0 nonprod|prod" >&2; exit 1 ;;
esac

REPO=mycloudops-source-code/terraform-gcp-network
BUCKET="gs://$PROJECT-tfstate"
POOL=github-actions
PROVIDER=terraform-gcp-network

PROJECT_NUMBER=$(gcloud projects describe "$PROJECT" --format='value(projectNumber)')
POOL_PATH="principalSet://iam.googleapis.com/projects/$PROJECT_NUMBER/locations/global/workloadIdentityPools/$POOL"
PLAN_SA="terraform-plan@$PROJECT.iam.gserviceaccount.com"
APPLY_SA="terraform-apply@$PROJECT.iam.gserviceaccount.com"

# New accounts and pools can take a few seconds to become usable.
retry() {
  local i
  for i in 1 2 3 4 5; do
    "$@" >/dev/null && return 0
    echo "Retrying in 10s ($i/5)..." >&2
    sleep 10
  done
  echo "Failed: $*" >&2
  return 1
}

gcloud services enable iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com \
  cloudresourcemanager.googleapis.com --project="$PROJECT"

for name in terraform-plan terraform-apply; do
  gcloud iam service-accounts describe "$name@$PROJECT.iam.gserviceaccount.com" --project="$PROJECT" >/dev/null 2>&1 ||
    gcloud iam service-accounts create "$name" --project="$PROJECT" --display-name="GitHub Actions $name"
done

gcloud iam workload-identity-pools describe "$POOL" --project="$PROJECT" --location=global >/dev/null 2>&1 ||
  gcloud iam workload-identity-pools create "$POOL" --project="$PROJECT" --location=global --display-name="GitHub Actions"

# The condition rejects tokens from every other GitHub repo. An existing provider is updated,
# so run this again after changing REPO.
if gcloud iam workload-identity-pools providers describe "$PROVIDER" --workload-identity-pool="$POOL" \
  --project="$PROJECT" --location=global >/dev/null 2>&1; then
  provider_action=update-oidc
else
  provider_action=create-oidc
fi

retry gcloud iam workload-identity-pools providers "$provider_action" "$PROVIDER" \
  --workload-identity-pool="$POOL" --project="$PROJECT" --location=global \
  --issuer-uri=https://token.actions.githubusercontent.com \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.ref=assertion.ref,attribute.environment=has(assertion.environment) ? assertion.environment : 'none'" \
  --attribute-condition="assertion.repository == '$REPO'"

# Who can use each account
retry gcloud iam service-accounts add-iam-policy-binding "$PLAN_SA" --project="$PROJECT" \
  --role=roles/iam.workloadIdentityUser --member="$POOL_PATH/attribute.repository/$REPO"

for branch in $APPLY_BRANCHES; do
  retry gcloud iam service-accounts add-iam-policy-binding "$APPLY_SA" --project="$PROJECT" \
    --role=roles/iam.workloadIdentityUser --member="$POOL_PATH/attribute.environment/$branch"
done

# What each account can do. Neither has permission to delete the state bucket, but the apply
# account manages the bucket, including who has access to it.
retry gcloud projects add-iam-policy-binding "$PROJECT" --condition=None \
  --role=roles/compute.networkViewer --member="serviceAccount:$PLAN_SA"

# networkAdmin can't change firewall rules, so the apply account also needs securityAdmin.
for role in roles/compute.networkAdmin roles/compute.securityAdmin; do
  retry gcloud projects add-iam-policy-binding "$PROJECT" --condition=None \
    --role="$role" --member="serviceAccount:$APPLY_SA"
done

for role in roles/storage.legacyBucketReader roles/storage.objectViewer; do
  retry gcloud storage buckets add-iam-policy-binding "$BUCKET" --role="$role" --member="serviceAccount:$PLAN_SA"
done

for role in roles/storage.legacyBucketOwner roles/storage.objectAdmin; do
  retry gcloud storage buckets add-iam-policy-binding "$BUCKET" --role="$role" --member="serviceAccount:$APPLY_SA"
done

echo "Done. GitHub Actions in $REPO can now log in to $PROJECT (project number $PROJECT_NUMBER)."
