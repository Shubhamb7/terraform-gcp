resource "google_compute_network" "myvpc" {
  name                    = var.network_name
  auto_create_subnetworks = var.auto_create_subnetworks
}

# VMs here should have no external IP. They can still reach Google APIs privately.
resource "google_compute_subnetwork" "private" {
  count = length(var.private_subnets)

  name                     = "${var.network_name}-private-${count.index + 1}"
  region                   = var.region
  ip_cidr_range            = var.private_subnets[count.index]
  network                  = google_compute_network.myvpc.id
  private_ip_google_access = true
}

# For VMs that need an external IP.
resource "google_compute_subnetwork" "public" {
  count = length(var.public_subnets)

  name          = "${var.network_name}-public-${count.index + 1}"
  region        = var.region
  ip_cidr_range = var.public_subnets[count.index]
  network       = google_compute_network.myvpc.id
}

# The original single subnet becomes the first private one, so its range is freed before reuse.
moved {
  from = google_compute_subnetwork.mysubnet
  to   = google_compute_subnetwork.private[0]
}
