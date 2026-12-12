output "vpc_id" {
  value       = module.vpc.vpc_id
  description = "VPC ID."
}
output "public_subnet_ids" {
  value       = module.vpc.public_subnet_ids
  description = "Public subnet IDs."
}
output "private_subnet_ids" {
  value       = module.vpc.private_subnet_ids
  description = "Private subnet IDs."
}
output "nat_gateway_id" {
  value       = module.vpc.nat_gateway_id
  description = "NAT Gateway ID."
}
output "ecr_repository_url" {
  value       = module.ecr.repository_url
  description = "Private ECR image repository."
}
output "eks_cluster_name" {
  value       = module.eks.cluster_name
  description = "EKS Kubernetes cluster name."
}
output "eks_cluster_endpoint" {
  value       = module.eks.cluster_endpoint
  description = "EKS API server endpoint."
}
output "eks_node_group_name" {
  value       = module.eks.node_group_name
  description = "EKS managed node group name."
}
