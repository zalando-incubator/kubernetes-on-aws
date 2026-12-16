output "cluster_id" {
  value = nebius_mk8s_v1_cluster.this.id
}

output "node_group_ids" {
  value = { for name, group in nebius_mk8s_v1_node_group.pool : name => group.id }
}
