variable "aws_region" {
  description = "AWS region for database resources."
  type        = string
  default     = "us-west-2"
}

variable "admin_profile" {
  description = "AWS CLI profile authorized to manage IAM policies."
  type        = string
  default     = "default"
}

variable "iam_group_name" {
  description = "Existing IAM group used by the Terraform deployment user."
  type        = string
  default     = "terraform-lesson-5-group"
}

variable "resource_prefix" {
  description = "Prefix restricting access to lesson-specific resources."
  type        = string
  default     = "final-project"
}

variable "database_secret_arn" {
  description = "ARN of the RDS secret that Terraform deployment user may read."
  type        = string
  default     = null
}
