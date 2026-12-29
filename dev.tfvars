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

# Attach a group to a VM by adding its name to the VM's network tags.
firewall_groups = {
  web = {
    allow-http = {
      protocol      = "tcp"
      ports         = ["80", "443"]
      source_ranges = ["0.0.0.0/0"]
    }
  }

  app = {
    allow-web = {
      protocol      = "tcp"
      ports         = ["8080"]
      source_groups = ["web"]
    }
  }

  ssh = {
    # Google's Identity-Aware Proxy range, so SSH isn't open to the internet.
    allow-iap = {
      protocol      = "tcp"
      ports         = ["22"]
      source_ranges = ["35.235.240.0/20"]
    }
  }
}

# Shared with qa, and managed here.
state_bucket_name   = "home-nonprod-tfstate"
manage_state_bucket = true
