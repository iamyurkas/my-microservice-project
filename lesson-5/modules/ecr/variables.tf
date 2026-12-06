variable "ecr_name" {
  description = "Name of the private ECR repository."
  type        = string
}

variable "scan_on_push" {
  description = "Whether to scan images when pushed to ECR."
  type        = bool
  default     = true
}
