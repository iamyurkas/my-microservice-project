output "release_name" {
  description = "Helm release name."
  value       = helm_release.jenkins.name
}

output "namespace" {
  description = "Kubernetes namespace."
  value       = var.namespace
}
