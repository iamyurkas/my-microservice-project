module "jenkins" {
  source = "./modules/jenkins"

  depends_on = [
    module.eks,
    kubernetes_storage_class_v1.gp3
  ]
}
