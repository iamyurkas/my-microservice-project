output "s3_bucket_name" { value = aws_s3_bucket.state.id }
output "s3_bucket_url" { value = "s3://${aws_s3_bucket.state.id}" }
output "dynamodb_table_name" { value = aws_dynamodb_table.locks.name }
