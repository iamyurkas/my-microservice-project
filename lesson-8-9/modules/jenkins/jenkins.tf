terraform {
  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
  }
}

resource "helm_release" "jenkins" {
  name       = "jenkins"
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = "5.15.2"

  namespace        = "jenkins"
  create_namespace = true

  values = [
    file("${path.module}/values.yaml")
  ]

  wait    = true
  atomic  = true
  timeout = 900
}
