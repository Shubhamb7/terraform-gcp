variable "project_id" {
  description = "ID of the GCP project to deploy into."
  type        = string
}

variable "region" {
  description = "Region for the provider and the subnets."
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

variable "private_subnets" {
  description = "IPv4 CIDR ranges of the private subnets, named <network_name>-private-1, -2 and so on. Add new ranges at the end: the position sets the name."
  type        = list(string)

  validation {
    condition     = alltrue([for cidr in var.private_subnets : can(cidrnetmask(cidr))])
    error_message = "Every entry in private_subnets must be a valid IPv4 CIDR range, such as 10.128.0.0/24."
  }
}

variable "public_subnets" {
  description = "IPv4 CIDR ranges of the public subnets, named <network_name>-public-1, -2 and so on. Add new ranges at the end: the position sets the name."
  type        = list(string)

  validation {
    condition     = alltrue([for cidr in var.public_subnets : can(cidrnetmask(cidr))])
    error_message = "Every entry in public_subnets must be a valid IPv4 CIDR range, such as 10.128.0.0/24."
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
