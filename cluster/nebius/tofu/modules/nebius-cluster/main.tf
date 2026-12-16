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

resource "nebius_mk8s_v1_node_group" "pool" {
  for_each = var.node_pools

  name      = "${var.name}-${each.key}"
  parent_id = nebius_mk8s_v1_cluster.this.id
  labels    = merge(local.labels, { workload = each.value.kind == "gpu" ? "gpu" : "system" })

  autoscaling = {
    min_node_count = each.value.min_size
    max_node_count = each.value.max_size
  }

  template = {
    resources = {
      platform = each.value.platform
      preset   = each.value.preset
    }
    boot_disk = {
      type           = "NETWORK_SSD"
      size_gibibytes = each.value.disk_size_gib
    }
    gpu_settings = each.value.kind == "gpu" ? {
      dra            = each.value.gpu_dra
      drivers_preset = each.value.gpu_drivers_preset
    } : null
    taints = each.value.kind == "gpu" ? [
      {
        key    = "nvidia.com/gpu"
        value  = "true"
        effect = "NO_SCHEDULE"
      }
    ] : null
    metadata = each.value.kind == "gpu" && each.value.gpu_dra ? {
      labels = {
        "zalando.org/nvidia-dra-enabled" = "true"
      }
    } : null
  }

  lifecycle {
    precondition {
      condition     = length("${var.name}-${each.key}") <= 63
      error_message = "The cluster name and node pool name must fit in a 63-character Nebius node group name."
    }
  }
}
