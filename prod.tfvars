project_id              = "home-prod"
region                  = "us-central1"
network_name            = "vpc1"
auto_create_subnetworks = false
subnet_name             = "subnet1"
subnet_cidr             = "10.128.2.0/24"

# Used only by prod.
state_bucket_name   = "home-prod-tfstate"
manage_state_bucket = true
