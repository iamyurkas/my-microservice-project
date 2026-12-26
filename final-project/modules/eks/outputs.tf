output "cluster_name" { value = aws_eks_cluster.main.name }
output "cluster_endpoint" { value = aws_eks_cluster.main.endpoint }
output "cluster_ca_data" { value = aws_eks_cluster.main.certificate_authority[0].data }
output "node_group_name" { value = aws_eks_node_group.main.node_group_name }

output "cluster_security_group_id" {
  description = "EKS cluster security group ID."
  value       = aws_eks_cluster.main.vpc_config[0].cluster_security_group_id
}
