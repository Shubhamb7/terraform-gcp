project_id              = "home-nonprod"
region                  = "us-central1"
network_name            = "vpc1"
auto_create_subnetworks = false

private_subnets = [
  "10.128.0.0/24",
  "10.128.1.0/24",
]

public_subnets = [
  "10.128.10.0/24",
]

# Shared with qa, and managed here.
state_bucket_name   = "home-nonprod-tfstate"
manage_state_bucket = true
