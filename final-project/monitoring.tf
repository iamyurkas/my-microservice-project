module "monitoring" {
  source = "./modules/monitoring"

  depends_on = [
    module.eks,
    kubernetes_storage_class_v1.gp3
  ]
}
