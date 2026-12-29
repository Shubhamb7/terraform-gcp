locals {
  # One entry per rule, keyed "<group>-<rule>", so adding or removing a rule leaves the others alone.
  firewall_rules = merge([
    for group, rules in var.firewall_groups : {
      for name, rule in rules : "${group}-${name}" => merge(rule, { group = group })
    }
  ]...)
}

# A group applies to every VM in this network that has the group's name as a network tag.
resource "google_compute_firewall" "group" {
  for_each = local.firewall_rules

  name          = "${var.network_name}-${each.key}"
  network       = google_compute_network.myvpc.id
  direction     = "INGRESS"
  target_tags   = [each.value.group]
  source_ranges = each.value.source_ranges
  source_tags   = each.value.source_groups

  allow {
    protocol = each.value.protocol
    ports    = each.value.ports
  }
}
