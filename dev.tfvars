project_id              = "home-nonprod"
region                  = "us-central1"
network_name            = "vpc1"
auto_create_subnetworks = false
subnet_name             = "subnet1"
subnet_cidr             = "10.128.0.0/24"

# Shared with qa, and managed here.
state_bucket_name   = "home-nonprod-tfstate"
manage_state_bucket = true
