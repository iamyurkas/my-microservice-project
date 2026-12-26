resource "aws_eks_addon" "metrics_server" {
  cluster_name  = module.eks.cluster_name
  addon_name    = "metrics-server"
  addon_version = "v0.9.1-eksbuild.2"

  depends_on = [
    module.eks
  ]

  tags = {
    Project = var.project_name
  }
}
