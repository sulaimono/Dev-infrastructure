# Helm release to install ArgoCD in the EKS cluster
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  namespace        = "argocd"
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

  depends_on = [module.eks]
}

# Helm release in setup my applications in ArgoCD, including the ArgoCD application itself (argocd-self).
resource "helm_release" "argocd_self" {
  name       = "argocd-self"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = var.argocd_apps_chart_version # pin this too
  namespace  = "argocd"

  values = [yamlencode({
    applications = {

      # 1st Application: ArgoCD itself, to manage its own configuration and updates
      argocd = {
        namespace = "argocd"
        project   = "default"
        sources = [
          {
            repoURL        = "https://argoproj.github.io/argo-helm"
            chart          = "argo-cd"
            targetRevision = var.argocd_chart_version
            helm           = { valueFiles = ["$values/config/argocd-values.yaml"] }
          },
          {
            repoURL        = var.gitops_repo_url
            targetRevision = "main"
            ref            = "values"
          }
        ]
        destination = { server = "https://kubernetes.default.svc", namespace = "argocd" }
        syncPolicy  = { automated = { prune = true, selfHeal = true } }
      }

      # 2nd Application: realmile, the application we want to deploy and manage with ArgoCD
      realmile = {
        namespace = "argocd" # where the Application object lives (always argocd)
        project   = "default"
        source = {
          repoURL        = var.gitops_repo_url
          targetRevision = "main"
          path           = "."
        }
        destination = {
          server    = "https://kubernetes.default.svc"
          namespace = "realmile" # where your app runs
        }
        syncPolicy = {
          automated = { prune = true, selfHeal = true }
        }
      }
    }
  })]

  depends_on = [helm_release.argocd]
}

# Helm release to setup the monitoring tools in the argoCD
resource "helm_release" "monitoring" {
  name             = "kube-prometheus-stack"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = var.kube_prometheus_stack_version
  namespace        = "monitoring"
  create_namespace = true
  timeout          = 900

  values = [
    file("${path.module}/config/monitoring-values.yaml"),
    yamlencode({
      grafana = { adminPassword = var.grafana_admin_password }
      alertmanager = {
        extraSecret = {
          name = "alertmanager-notifiers"
          data = { "slack-webhook" = var.slack_webhook_url }
        }
      }
    }),
  ]
  depends_on = [module.eks]
}