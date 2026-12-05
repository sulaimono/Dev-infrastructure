module "vpc" {
  source = "git::https://github.com/sulaimono/modules.git//aws_vpc?ref=v1.1.1"

  project_name            = var.project_name
  aws_region              = var.aws_region
  cidr_block              = var.cidr_block
  pub_subnet1_cidr_block  = var.pub_subnet1_cidr_block
  pub_subnet2_cidr_block  = var.pub_subnet2_cidr_block
  priv_subnet1_cidr_block = var.priv_subnet1_cidr_block
  priv_subnet2_cidr_block = var.priv_subnet2_cidr_block

}

module "iam" {
  source = "git::https://github.com/sulaimono/modules.git//aws_iam?ref=v1.1.1"

  project_name = var.project_name
}


module "eks" {
  source = "git::https://github.com/sulaimono/modules.git//aws_eks?ref=v1.1.1"

  project_name       = var.project_name
  cluster_role_arn   = module.iam.cluster_role_arn
  cluster_version    = var.cluster_version
  node_role_arn      = module.iam.node_role_arn
  priv_subnet1       = module.vpc.priv_subnet1
  priv_subnet2       = module.vpc.priv_subnet2
  depends_on         = [module.iam]
  cluster_admin_arns = var.cluster_admin_arns
}

module "helm_release" {
  source = "git::https://github.com/sulaimono/modules.git//helm_release?ref=v1.1.1"

  argocd_chart_version            = var.argocd_chart_version
  argocd_apps_chart_version       = var.argocd_apps_chart_version
  gitops_repo_url                 = var.gitops_repo_url
  gitops_ssh_private_key          = var.gitops_ssh_private_key
  namespace                       = var.namespace
  grafana_admin_password          = var.grafana_admin_password
  kube_prometheus_stack_version   = var.kube_prometheus_stack_version
  slack_webhook_url               = var.slack_webhook_url
  namespace_kube_prometheus_stack = var.namespace_kube_prometheus_stack

  depends_on = [module.eks]
}