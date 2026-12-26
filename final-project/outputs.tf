output "vpc_id" {
  description = "VPC ID."
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = module.vpc.private_subnet_ids
}

output "database_identifier" {
  description = "Database instance or cluster identifier."
  value       = module.rds.identifier
}

output "database_engine" {
  description = "Effective database engine."
  value       = module.rds.engine
}

output "database_engine_version" {
  description = "Actual database engine version."
  value       = module.rds.engine_version
}

output "database_endpoint" {
  description = "Database hostname."
  value       = module.rds.endpoint
}

output "database_reader_endpoint" {
  description = "Aurora reader endpoint."
  value       = module.rds.reader_endpoint
}

output "database_port" {
  description = "Database connection port."
  value       = module.rds.port
}

output "database_name" {
  description = "Initial database name."
  value       = module.rds.database_name
}

output "database_master_username" {
  description = "Database master username."
  value       = module.rds.master_username
}

output "database_master_user_secret_arn" {
  description = "Secrets Manager secret ARN."
  value       = module.rds.master_user_secret_arn
}

output "database_security_group_id" {
  description = "Database security group ID."
  value       = module.rds.security_group_id
}

output "database_subnet_group_name" {
  description = "Database subnet group name."
  value       = module.rds.db_subnet_group_name
}

output "database_parameter_group_name" {
  description = "Database instance parameter group."
  value       = module.rds.parameter_group_name
}

output "database_cluster_parameter_group_name" {
  description = "Aurora cluster parameter group."
  value       = module.rds.cluster_parameter_group_name
}

output "database_arn" {
  description = "Database resource ARN."
  value       = module.rds.arn
}

output "ecr_repository_url" {
  description = "ECR repository URL."
  value       = module.ecr.repository_url
}

output "eks_cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "EKS API endpoint."
  value       = module.eks.cluster_endpoint
}

output "eks_node_group_name" {
  description = "EKS managed node group name."
  value       = module.eks.node_group_name
}
