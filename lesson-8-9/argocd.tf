module "argocd" {
  source = "./modules/argocd"

  depends_on = [
    module.eks
  ]
}
