output "cluster_id" {
  value = nebius_mk8s_v1_cluster.this.id
}

output "cpu_node_group_id" {
  value = nebius_mk8s_v1_node_group.cpu.id
}

output "gpu_node_group_id" {
  value = try(nebius_mk8s_v1_node_group.gpu[0].id, null)
}
