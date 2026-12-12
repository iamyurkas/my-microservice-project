provider "helm" {
  kubernetes = {
    config_path    = pathexpand("~/.kube/config")
    config_context = "lesson-8-9-eks"
  }
}
