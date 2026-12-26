module "jenkins" {
  source = "./modules/jenkins"

  depends_on = [
    module.eks,
    kubernetes_storage_class_v1.gp3,
    aws_eks_pod_identity_association.jenkins_ecr
  ]
}
