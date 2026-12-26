variable "chart_version" {
  description = "Helm chart version."
  type        = string
  default     = "10.20.9"
}

variable "namespace" {
  description = "Kubernetes namespace."
  type        = string
  default     = "argocd"
}

variable "deploy_application" {
  description = "Deploy GitOps application definitions."
  type        = bool
  default     = true
}
