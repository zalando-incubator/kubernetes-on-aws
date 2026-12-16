variable "name" {
  description = "Cluster name. Node group names are derived by appending their pool names."
  type        = string

  validation {
    condition     = length(var.name) <= 63 && can(regex("^[A-Za-z0-9]([A-Za-z0-9_-]*[A-Za-z0-9])?$", var.name))
    error_message = "Name must be at most 63 characters, using letters, digits, hyphens or underscores, and start and end with a letter or digit."
  }
}

variable "project_id" {
  description = "Nebius project ID in the desired region."
  type        = string
}

variable "subnet_id" {
  description = "Subnet for the cluster and node groups; null uses the project default."
  type        = string
  default     = null
}

variable "kubernetes_version" {
  description = "Desired Kubernetes major.minor version."
  type        = string
  default     = "1.36"
}

variable "public_endpoint" {
  description = "Enable the public Kubernetes API endpoint."
  type        = bool
  default     = true
}

variable "public_endpoint_allowed_cidrs" {
  description = "Public API CIDR allowlist. Null or an empty list means unrestricted access."
  type        = list(string)
  default     = null
}

variable "oidc_providers" {
  description = "OIDC issuers trusted by the cluster; set to an empty list to disable these issuers."
  type = list(object({
    name            = string
    url             = string
    audiences       = list(string)
    username_claim  = string
    username_prefix = string
  }))
  default = [
    {
      name            = "zamp-poc-1-euc1-test"
      url             = "https://oidc.eks.eu-central-1.amazonaws.com/id/6934A13979C265588FDB24BAAEABDECA"
      audiences       = ["nebius-k8s"]
      username_claim  = "sub"
      username_prefix = "zamp-poc-1-euc1-test:"
    },
    {
      name            = "stups-euc1-test"
      url             = "https://oidc.eks.eu-central-1.amazonaws.com/id/0DEB3E2A06A0A1556C028CCA23C0EC8B"
      audiences       = ["nebius-k8s"]
      username_claim  = "sub"
      username_prefix = "stups-euc1-test:"
    },
  ]
}

variable "node_pools" {
  description = "Nebius node pools keyed by stable registry name."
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

  validation {
    condition = alltrue([for name, pool in var.node_pools : try(
      can(regex("^[A-Za-z0-9]([A-Za-z0-9_-]*[A-Za-z0-9])?$", name)) &&
      contains(["cpu", "gpu"], pool.kind) &&
      length(trimspace(pool.platform)) > 0 && length(trimspace(pool.preset)) > 0 &&
      pool.min_size >= 0 && pool.min_size == floor(pool.min_size) &&
      pool.max_size >= pool.min_size && pool.max_size == floor(pool.max_size) &&
      pool.disk_size_gib > 0 && pool.disk_size_gib == floor(pool.disk_size_gib) &&
      pool.gpu_dra != null,
      false
    )])
    error_message = "Each pool needs a valid name, cpu/gpu kind, platform, preset, integer scaling bounds and positive disk size."
  }
}
