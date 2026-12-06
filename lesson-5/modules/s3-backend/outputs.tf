output "s3_bucket_name" {
  description = "State bucket name."
  value       = aws_s3_bucket.state.id
}

output "s3_bucket_url" {
  description = "State bucket as an S3 URI."
  value       = "s3://${aws_s3_bucket.state.id}"
}

output "dynamodb_table_name" {
  description = "Lock table name."
  value       = aws_dynamodb_table.locks.name
}
