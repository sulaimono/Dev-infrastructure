module "vpc" {
  source = "git::https://github.com/sulaimono/modules.git//aws_vpc?ref=main"

  project_name            = var.project_name
  aws_region              = var.aws_region
  cidr_block              = var.cidr_block
  pub_subnet1_cidr_block  = var.pub_subnet1_cidr_block
  pub_subnet2_cidr_block  = var.pub_subnet2_cidr_block
  priv_subnet1_cidr_block = var.priv_subnet1_cidr_block
  priv_subnet2_cidr_block = var.priv_subnet2_cidr_block

}

module "iam" {
  source = "git::https://github.com/sulaimono/modules.git//aws_iam?ref=main"

  project_name = var.project_name
}


module "eks" {
  source = "git::https://github.com/sulaimono/modules.git//aws_eks?ref=main"

  project_name       = var.project_name
  cluster_role_arn   = module.iam.cluster_role_arn
  cluster_version    = var.cluster_version
  node_role_arn      = module.iam.node_role_arn
  priv_subnet1       = module.vpc.priv_subnet1
  priv_subnet2       = module.vpc.priv_subnet2
  depends_on         = [module.iam]
  cluster_admin_arns = var.cluster_admin_arns
}

/*
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  namespace        = var.namespace
  create_namespace = true
  wait             = true
  atomic           = true
  timeout          = 600

  values = [
    file("${path.module}/config/argocd-values.yaml"),
    yamlencode({
      configs = {
        repositories = {
          gitops = {
            name          = "gitops"
            type          = "git"
            url           = var.gitops_repo_url
            sshPrivateKey = var.gitops_ssh_private_key
          }
        }
      }
    }),
  ]

  depends_on = [module.eks] # waits for the access entries, not just the cluster
}
*/