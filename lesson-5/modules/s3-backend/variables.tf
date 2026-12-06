variable "bucket_name" {
  description = "Globally unique name of the S3 bucket used for Terraform state."
  type        = string
}

variable "table_name" {
  description = "Name of the DynamoDB lock table."
  type        = string
}
