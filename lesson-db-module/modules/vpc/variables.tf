variable "vpc_cidr_block" { type = string }
variable "public_subnets" {
  type = list(string)
  validation {
    condition     = length(var.public_subnets) == 3
    error_message = "Exactly three public CIDRs are required."
  }
}
variable "private_subnets" {
  type = list(string)
  validation {
    condition     = length(var.private_subnets) == 3
    error_message = "Exactly three private CIDRs are required."
  }
}
variable "availability_zones" {
  type = list(string)
  validation {
    condition     = length(var.availability_zones) == 3
    error_message = "Exactly three AZs are required."
  }
}
variable "vpc_name" { type = string }

variable "enable_nat_gateway" {
  description = "Whether to create a NAT Gateway for private subnets."
  type        = bool
  default     = true
}
