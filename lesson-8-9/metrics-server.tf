resource "aws_eks_addon" "metrics_server" {
  cluster_name  = "lesson-8-9-eks"
  addon_name    = "metrics-server"
  addon_version = "v0.9.1-eksbuild.2"

  depends_on = [
    module.eks
  ]

  tags = {
    Project = "lesson-8-9"
  }
}
