output "iam_group_name" {
  description = "IAM group receiving the database deployment permissions."
  value       = var.iam_group_name
}

output "iam_policy_name" {
  description = "Name of the inline IAM policy."
  value       = aws_iam_group_policy.rds.name
}
