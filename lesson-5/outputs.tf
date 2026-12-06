output "s3_bucket_url" {
  description = "S3 URI used to store Terraform state."
  value       = module.s3_backend.s3_bucket_url
}

output "dynamodb_table_name" {
  description = "DynamoDB lock table name."
  value       = module.s3_backend.dynamodb_table_name
}

output "vpc_id" {
  description = "ID of the lesson-5 VPC."
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs in three availability zones."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs in three availability zones."
  value       = module.vpc.private_subnet_ids
}

output "nat_gateway_id" {
  description = "Single NAT Gateway shared by the three private subnets."
  value       = module.vpc.nat_gateway_id
}

output "ecr_repository_url" {
  description = "URL of the private ECR repository."
  value       = module.ecr.repository_url
}
