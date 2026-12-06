variable "vpc_cidr_block" {
  description = "IPv4 CIDR block of the VPC."
  type        = string
}

variable "public_subnets" {
  description = "Exactly three IPv4 CIDRs for public subnets."
  type        = list(string)

  validation {
    condition     = length(var.public_subnets) == 3
    error_message = "Provide exactly three public subnet CIDRs."
  }
}

variable "private_subnets" {
  description = "Exactly three IPv4 CIDRs for private subnets."
  type        = list(string)

  validation {
    condition     = length(var.private_subnets) == 3
    error_message = "Provide exactly three private subnet CIDRs."
  }
}

variable "availability_zones" {
  description = "Exactly three availability zones, one per subnet pair."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) == 3
    error_message = "Provide exactly three availability zones."
  }
}

variable "vpc_name" {
  description = "Name tag prefix of the VPC and its resources."
  type        = string
}
