locals {
  labels = {
    environment = "test" // TODO: inject from cluster environment
  }
}

resource "nebius_mk8s_v1_cluster" "this" {
  name      = var.name
  parent_id = var.project_id
  labels    = local.labels

  control_plane = {
    version   = var.kubernetes_version
    subnet_id = var.subnet_id
    endpoints = var.public_endpoint ? {
      public_endpoint = {
        allowed_cidrs = var.public_endpoint_allowed_cidrs
      }
    } : null
    authentication = length(var.oidc_providers) > 0 ? {
      oidc = [for provider in var.oidc_providers : {
        name = provider.name
        issuer = {
          url       = provider.url
          audiences = provider.audiences
        }
        claim_mappings = {
          username = {
            claim  = provider.username_claim
            prefix = provider.username_prefix
          }
        }
      }]
    } : null
  }
}

resource "nebius_mk8s_v1_node_group" "cpu" {
  name      = "${var.name}-cpu-1"
  parent_id = nebius_mk8s_v1_cluster.this.id
  labels    = merge(local.labels, { workload = "system" })

  autoscaling = {
    min_node_count = 0
    max_node_count = var.cpu_nodes
  }

  template = {
    resources = {
      platform = var.cpu_platform
      preset   = var.cpu_preset
    }
    boot_disk = {
      type           = "NETWORK_SSD"
      size_gibibytes = var.disk_size_gibibytes
    }
  }
}

resource "nebius_mk8s_v1_node_group" "gpu" {
  count     = var.gpu_enabled ? 1 : 0
  name      = "${var.name}-gpu-1"
  parent_id = nebius_mk8s_v1_cluster.this.id
  labels    = merge(local.labels, { workload = "gpu" })

  autoscaling = {
    min_node_count = 0
    max_node_count = var.gpu_nodes
  }

  template = {
    resources = {
      platform = var.gpu_platform
      preset   = var.gpu_preset
    }
    boot_disk = {
      type           = "NETWORK_SSD"
      size_gibibytes = var.disk_size_gibibytes
    }
    gpu_settings = {
      dra            = true
      drivers_preset = var.gpu_drivers_preset
    }
    taints = [
      {
        key    = "nvidia.com/gpu"
        value  = "true"
        effect = "NO_SCHEDULE"
      }
    ]
    metadata = {
      labels = {
        "zalando.org/nvidia-dra-enabled" = "true"
      }
    }
  }
}
