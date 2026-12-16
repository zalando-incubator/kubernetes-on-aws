terraform {
  required_version = ">= 1.5.0"

  required_providers {
    nebius = {
      source  = "registry.terraform.io/nebius/nebius"
      version = "~> 0.6.81"
    }
  }
}
