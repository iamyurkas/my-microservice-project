output "release_name" {
  description = "Monitoring Helm release name."
  value       = helm_release.monitoring.name
}

output "namespace" {
  description = "Monitoring namespace."
  value       = var.namespace
}

output "grafana_service_name" {
  description = "Grafana Kubernetes service."
  value       = "grafana"
}
