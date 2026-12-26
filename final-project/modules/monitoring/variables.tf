variable "chart_version" {
  description = "Kube Prometheus Stack Helm chart version."
  type        = string
  default     = "96.10.0"
}

variable "namespace" {
  description = "Monitoring namespace."
  type        = string
  default     = "monitoring"
}
