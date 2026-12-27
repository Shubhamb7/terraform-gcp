project_id              = "home-nonprod"
region                  = "us-central1"
network_name            = "vpc1-qa"
auto_create_subnetworks = false
subnet_name             = "subnet1-qa"
subnet_cidr             = "10.128.1.0/24"

# Shared with dev, which manages it.
state_bucket_name   = "home-nonprod-tfstate"
manage_state_bucket = false
