resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.chart_version

  namespace        = var.namespace
  create_namespace = true

  values = [
    file("${path.module}/values.yaml")
  ]

  wait    = true
  atomic  = true
  timeout = 900
}

resource "helm_release" "applications" {
  count = var.deploy_application ? 1 : 0

  name      = "argocd-applications"
  chart     = "${path.module}/charts"
  namespace = var.namespace

  wait    = true
  atomic  = true
  timeout = 300

  depends_on = [helm_release.argocd]
}
