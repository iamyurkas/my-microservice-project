variable "bucket_name" {
  description = "Globally unique S3 state bucket name."
  type        = string
}
variable "table_name" {
  description = "DynamoDB state lock table name."
  type        = string
}
