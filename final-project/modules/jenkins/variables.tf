variable "chart_version" {
  description = "Helm chart version."
  type        = string
  default     = "5.15.2"
}

variable "namespace" {
  description = "Kubernetes namespace."
  type        = string
  default     = "jenkins"
}
