variable "name" {
  description = "Cluster name. Node group names are derived by adding -cpu-1 and -gpu-1."
  type        = string

  validation {
    condition     = length(var.name) <= 57 && can(regex("^[A-Za-z0-9]([A-Za-z0-9_-]*[A-Za-z0-9])?$", var.name))
    error_message = "Name must be at most 57 characters, using letters, digits, hyphens or underscores, and start and end with a letter or digit."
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

variable "cpu_nodes" {
  description = "Fixed number of CPU nodes."
  type        = number
  default     = 2
}

variable "cpu_platform" {
  description = "CPU node platform."
  type        = string
  default     = "cpu-d3"
}

variable "cpu_preset" {
  description = "CPU node preset."
  type        = string
  default     = "4vcpu-16gb"
}

variable "gpu_enabled" {
  description = "Create a GPU node group with DRA enabled."
  type        = bool
  default     = true
}

variable "gpu_nodes" {
  description = "Fixed number of GPU nodes when the GPU group is enabled."
  type        = number
  default     = 1
}

variable "gpu_platform" {
  description = "GPU platform available in the project's region."
  type        = string
  default     = "gpu-h200-sxm"
}

variable "gpu_preset" {
  description = "GPU node preset."
  type        = string
  default     = "1gpu-16vcpu-200gb"
}

variable "gpu_drivers_preset" {
  description = "Preinstalled NVIDIA driver preset; set to null to install drivers separately."
  type        = string
  default     = "cuda13.0"
}

variable "disk_size_gibibytes" {
  description = "Boot disk size in GiB for CPU and GPU nodes."
  type        = number
  default     = 128
}
