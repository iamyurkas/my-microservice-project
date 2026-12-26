variable "cluster_name" { type = string }
variable "kubernetes_version" { type = string }
variable "private_subnet_ids" {
  type = list(string)
  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "EKS requires private subnets across at least two AZs."
  }
}
variable "public_access_cidrs" { type = list(string) }
variable "node_instance_types" { type = list(string) }
variable "desired_nodes" { type = number }
variable "min_nodes" { type = number }
variable "max_nodes" { type = number }
