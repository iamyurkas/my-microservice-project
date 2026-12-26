module "argocd" {
  source             = "./modules/argo_cd"
  deploy_application = var.deploy_application

  depends_on = [module.eks]
}
