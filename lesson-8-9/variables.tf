variable "aws_region" {
  description = "Deployment region (backend.tf is configured for us-west-2)."
  type        = string
  default     = "us-west-2"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes minor version; verify availability before applying."
  type        = string
  default     = "1.36"
}

variable "cluster_public_access_cidrs" {
  description = "Allowed IPv4 CIDRs for the Kubernetes API public endpoint. Replace the demonstration default with your own /32 IP."
  type        = list(string)
  default     = ["0.0.0.0/0"] # Lab only. Do not use in production.
}
