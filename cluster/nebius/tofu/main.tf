terraform {
  required_version = ">= 1.10.0, < 2.0.0"
  required_providers {
    nebius = {
      source  = "registry.terraform.io/nebius/nebius"
      version = "= 0.6.81"
    }
  }
}

provider "nebius" {
  service_account = {
    credentials_file_env = "CLM_NEBIUS_CREDENTIALS_FILE"
  }
}

variable "cluster_name" { type = string }
variable "project_id" { type = string }
variable "public_endpoint_allowed_cidrs" {
  type = list(string)
  validation {
    condition     = length(var.public_endpoint_allowed_cidrs) > 0
    error_message = "Set at least one allowed CIDR for the public Kubernetes endpoint."
  }
}
variable "oidc_providers" {
  type = list(object({
    name            = string
    url             = string
    audiences       = list(string)
    username_claim  = string
    username_prefix = string
  }))
  default = []
}
variable "kubernetes_version" {
  type    = string
  default = "1.36"
}
variable "subnet_id" {
  type    = string
  default = null
}
variable "node_pools" {
  description = "Nebius node pools keyed by their stable registry names."
  type = map(object({
    kind               = string
    platform           = string
    preset             = string
    min_size           = number
    max_size           = number
    disk_size_gib      = number
    gpu_dra            = bool
    gpu_drivers_preset = string
  }))
}

module "cluster" {
  source                        = "./modules/nebius-cluster"
  name                          = var.cluster_name
  project_id                    = var.project_id
  subnet_id                     = var.subnet_id
  kubernetes_version            = var.kubernetes_version
  public_endpoint_allowed_cidrs = var.public_endpoint_allowed_cidrs
  oidc_providers                = var.oidc_providers
  node_pools                    = var.node_pools
}

output "cluster_id" {
  value = module.cluster.cluster_id
}

output "node_group_ids" {
  value = module.cluster.node_group_ids
}
