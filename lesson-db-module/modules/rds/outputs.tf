output "identifier" {
  description = "Database instance or Aurora cluster identifier."

  value = var.use_aurora ? (
    aws_rds_cluster.this[0].cluster_identifier
  ) : aws_db_instance.this[0].identifier
}

output "engine" {
  description = "Effective database engine."
  value       = local.engine
}

output "engine_version" {
  description = "Actual database engine version."

  value = var.use_aurora ? (
    aws_rds_cluster.this[0].engine_version_actual
  ) : aws_db_instance.this[0].engine_version_actual
}

output "use_aurora" {
  description = "Whether the database is an Aurora cluster."
  value       = var.use_aurora
}

output "endpoint" {
  description = "Database hostname without the port."

  value = var.use_aurora ? (
    aws_rds_cluster.this[0].endpoint
  ) : aws_db_instance.this[0].address
}

output "reader_endpoint" {
  description = "Aurora reader endpoint, or null for standalone RDS."

  value = var.use_aurora ? (
    aws_rds_cluster.this[0].reader_endpoint
  ) : null
}

output "port" {
  description = "Database connection port."
  value       = local.port
}

output "database_name" {
  description = "Initial database name."
  value       = var.database_name
}

output "master_username" {
  description = "Master database username."
  value       = var.master_username
}

output "master_user_secret_arn" {
  description = "ARN of the Secrets Manager secret containing master credentials."

  value = var.use_aurora ? (
    try(aws_rds_cluster.this[0].master_user_secret[0].secret_arn, null)
  ) : try(aws_db_instance.this[0].master_user_secret[0].secret_arn, null)
}

output "security_group_id" {
  description = "Database security group ID."
  value       = aws_security_group.this.id
}

output "db_subnet_group_name" {
  description = "Database subnet group name."
  value       = aws_db_subnet_group.this.name
}

output "parameter_group_name" {
  description = "Database instance parameter group name."
  value       = aws_db_parameter_group.this.name
}

output "cluster_parameter_group_name" {
  description = "Aurora cluster parameter group name, or null for standalone RDS."

  value = var.use_aurora ? (
    aws_rds_cluster_parameter_group.this[0].name
  ) : null
}

output "arn" {
  description = "Database instance or Aurora cluster ARN."

  value = var.use_aurora ? (
    aws_rds_cluster.this[0].arn
  ) : aws_db_instance.this[0].arn
}
