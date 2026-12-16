mock_provider "nebius" {
  mock_resource "nebius_mk8s_v1_cluster" {
    defaults = { id = "mk8scluster-e001234567890abcdef" }
  }
  mock_resource "nebius_mk8s_v1_node_group" {
    defaults = { id = "mk8snodegroup-e001234567890abcdef" }
  }
}

run "root_module_pools" {
  command = plan

  variables {
    cluster_name                  = "my-cluster"
    project_id                    = "project-e001234567890abcdef"
    public_endpoint_allowed_cidrs = ["192.0.2.0/24"]
    node_pools = {
      cpu-1 = {
        kind               = "cpu"
        platform           = "cpu-d3"
        preset             = "4vcpu-16gb"
        min_size           = 1
        max_size           = 3
        disk_size_gib      = 128
        gpu_dra            = false
        gpu_drivers_preset = null
      }
      gpu-1 = {
        kind               = "gpu"
        platform           = "gpu-h200-sxm"
        preset             = "1gpu-16vcpu-200gb"
        min_size           = 0
        max_size           = 2
        disk_size_gib      = 256
        gpu_dra            = true
        gpu_drivers_preset = "cuda13.0"
      }
    }
  }

  assert {
    condition     = toset(keys(output.node_group_ids)) == toset(["cpu-1", "gpu-1"])
    error_message = "The root module must pass registry pool names to the cluster module."
  }
}

run "multiple_node_pools" {
  command = apply

  module {
    source = "./modules/nebius-cluster"
  }

  variables {
    name       = "my-cluster"
    project_id = "project-e001234567890abcdef"
    node_pools = {
      cpu-1 = {
        kind               = "cpu"
        platform           = "cpu-d3"
        preset             = "4vcpu-16gb"
        min_size           = 1
        max_size           = 3
        disk_size_gib      = 128
        gpu_dra            = false
        gpu_drivers_preset = null
      }
      gpu-1 = {
        kind               = "gpu"
        platform           = "gpu-h200-sxm"
        preset             = "1gpu-16vcpu-200gb"
        min_size           = 0
        max_size           = 2
        disk_size_gib      = 256
        gpu_dra            = true
        gpu_drivers_preset = "cuda13.0"
      }
      gpu-2 = {
        kind               = "gpu"
        platform           = "gpu-h100-sxm"
        preset             = "1gpu-16vcpu-200gb"
        min_size           = 0
        max_size           = 1
        disk_size_gib      = 128
        gpu_dra            = false
        gpu_drivers_preset = null
      }
    }
  }

  assert {
    condition     = length(nebius_mk8s_v1_node_group.pool) == 3
    error_message = "Each configured pool must produce one node group."
  }
  assert {
    condition     = nebius_mk8s_v1_node_group.pool["cpu-1"].name == "my-cluster-cpu-1" && nebius_mk8s_v1_node_group.pool["cpu-1"].template.resources.platform == "cpu-d3" && nebius_mk8s_v1_node_group.pool["cpu-1"].template.resources.preset == "4vcpu-16gb" && nebius_mk8s_v1_node_group.pool["cpu-1"].autoscaling.min_node_count == 1 && nebius_mk8s_v1_node_group.pool["cpu-1"].autoscaling.max_node_count == 3
    error_message = "CPU pool name, resources and autoscaling must follow the input."
  }
  assert {
    condition     = nebius_mk8s_v1_node_group.pool["cpu-1"].template.gpu_settings == null && nebius_mk8s_v1_node_group.pool["cpu-1"].template.taints == null
    error_message = "CPU pools must not receive GPU settings or taints."
  }
  assert {
    condition     = nebius_mk8s_v1_node_group.pool["gpu-1"].template.gpu_settings.dra == true && nebius_mk8s_v1_node_group.pool["gpu-1"].template.gpu_settings.drivers_preset == "cuda13.0" && nebius_mk8s_v1_node_group.pool["gpu-1"].template.boot_disk.size_gibibytes == 256 && nebius_mk8s_v1_node_group.pool["gpu-1"].template.metadata.labels["zalando.org/nvidia-dra-enabled"] == "true"
    error_message = "GPU DRA, driver, disk and node label must follow the input."
  }
  assert {
    condition     = nebius_mk8s_v1_node_group.pool["gpu-2"].template.gpu_settings.dra == false && nebius_mk8s_v1_node_group.pool["gpu-2"].template.metadata == null
    error_message = "Disabling DRA must not assign the DRA node label."
  }
}

run "remove_gpu_pools" {
  command = plan

  module {
    source = "./modules/nebius-cluster"
  }

  variables {
    name       = "my-cluster"
    project_id = "project-e001234567890abcdef"
    node_pools = {
      cpu-1 = {
        kind               = "cpu"
        platform           = "cpu-d3"
        preset             = "4vcpu-16gb"
        min_size           = 1
        max_size           = 3
        disk_size_gib      = 128
        gpu_dra            = false
        gpu_drivers_preset = null
      }
    }
  }

  assert {
    condition     = length(nebius_mk8s_v1_node_group.pool) == 1 && nebius_mk8s_v1_node_group.pool["cpu-1"].name == "my-cluster-cpu-1"
    error_message = "Removing GPU pools must leave the CPU pool in the configuration."
  }
}

run "no_node_pools" {
  command = plan

  module {
    source = "./modules/nebius-cluster"
  }

  variables {
    name       = "my-cluster"
    project_id = "project-e001234567890abcdef"
    node_pools = {}
  }

  assert {
    condition     = length(nebius_mk8s_v1_node_group.pool) == 0
    error_message = "An empty pool map must not create node groups."
  }
}

run "invalid_scaling_bounds" {
  command = plan

  module {
    source = "./modules/nebius-cluster"
  }

  variables {
    name       = "my-cluster"
    project_id = "project-e001234567890abcdef"
    node_pools = {
      cpu-1 = {
        kind               = "cpu"
        platform           = "cpu-d3"
        preset             = "4vcpu-16gb"
        min_size           = 3
        max_size           = 1
        disk_size_gib      = 128
        gpu_dra            = false
        gpu_drivers_preset = null
      }
    }
  }

  expect_failures = [var.node_pools]
}
