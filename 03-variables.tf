variable "project_id" {
  description = "ID of the GCP project to deploy into."
  type        = string
}

variable "region" {
  description = "Region for the provider and the subnet."
  type        = string
}

variable "network_name" {
  description = "Name of the VPC network."
  type        = string
}

variable "auto_create_subnetworks" {
  description = "Whether GCP creates a subnet in every region automatically."
  type        = bool
}

variable "subnet_name" {
  description = "Name of the subnet."
  type        = string
}

variable "subnet_cidr" {
  description = "Primary IPv4 range of the subnet, in CIDR notation."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.subnet_cidr))
    error_message = "subnet_cidr must be a valid IPv4 CIDR range, such as 10.128.0.0/24."
  }
}

variable "state_bucket_name" {
  description = "Name of the bucket holding this environment's state. Must match bucket in <env>.tfbackend."
  type        = string
}

variable "manage_state_bucket" {
  description = "Whether this environment manages its state bucket. Must be true in exactly one environment per bucket."
  type        = bool
}
