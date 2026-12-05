variable "project_name" {
  description = "The Infra Project Name"
  type        = string
}

variable "aws_region" {
  description = "The infra Region"
  type        = string
}

variable "cidr_block" {
  description = "The cidr block for the VPC"
  type        = string
}

variable "pub_subnet1_cidr_block" {
  description = "First Public subnet cidr block"
  type        = string
}

variable "pub_subnet2_cidr_block" {
  description = "Second Public Subnet cidr block"
  type        = string
}

variable "priv_subnet1_cidr_block" {
  description = "First Private subnet cidr block"
  type        = string
}

variable "priv_subnet2_cidr_block" {
  description = "Second Private Subnet cidr block"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version to be pinned"
  type        = string
}

variable "cluster_admin_arns" {
  description = "Cluster admin role for the project"
  type        = list(string)
}

variable "gitops_ssh_private_key" {
  description = "Ssh Private Key"
  type        = string
  sensitive   = true
}

variable "gitops_repo_url" {
  description = "gitops repo url"
  type        = string
}

variable "argocd_chart_version" {
  description = "Chart Version"
  type        = string
}

variable "argocd_apps_chart_version" {
  description = "Argocd-Apps Chart Version"
  type        = string
}

variable "kube_prometheus_stack_version" {
  description = "Kube Prometheus Stack Chart Version"
  type        = string
}

variable "grafana_admin_password" {
  description = "Grafana Admin Password"
  type        = string
  sensitive   = true
}

variable "slack_webhook_url" {
  description = "Slack Webhook URL for Grafana Alerts"
  type        = string
  sensitive   = true
}

variable "namespace" {
  description = "Namespace for ArgoCD"
  type        = string
}

variable "namespace_kube_prometheus_stack" {
  description = "Namespace for Kube Prometheus Stack"
  type        = string
}