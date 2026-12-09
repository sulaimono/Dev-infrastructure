# Dev Environment

Terraform root module for the **Dev** environment of the 3-tier app. It provisions an AWS VPC, the IAM roles, an EKS cluster, and bootstraps the cluster with Argo CD (GitOps) and kube-prometheus-stack (monitoring) via Helm.

All resources come from a shared, versioned Terraform modules repository, pinned to a release tag with `?ref=<tag>`.

## Architecture

```
            ┌──────────────────────────── VPC (<vpc-cidr>, <region>) ──────────────────────┐
            │  Public subnets  <public-subnet-1>, <public-subnet-2>                         │
            │  Private subnets <private-subnet-1>, <private-subnet-2>  ──►  EKS cluster     │
            └──────────────────────────────────────────────────────────────────────────────┘
                                                              │
                                     Helm releases ◄──────────┘
                                     ├── Argo CD + argocd-apps  → syncs from the GitOps repo
                                     └── kube-prometheus-stack  → Prometheus, Grafana, Slack alerts
```

| Module         | Source path      | Purpose                                                         |
| -------------- | ---------------- | --------------------------------------------------------------- |
| `vpc`          | `//aws_vpc`      | VPC with 2 public and 2 private subnets                         |
| `iam`          | `//aws_iam`      | EKS cluster role and node role                                  |
| `eks`          | `//aws_eks`      | EKS cluster in the private subnets, with admin access entries   |
| `helm_release` | `//helm_release` | Argo CD, argocd-apps (pointing at the GitOps repo), monitoring  |

Dependency order: `iam` → `eks` → `helm_release`. The Helm provider authenticates to the cluster with `aws eks get-token`, so the cluster must exist before Helm releases can be applied.

## Files

| File                       | Contents                                             |
| -------------------------- | ---------------------------------------------------- |
| `main.tf`                  | Module calls                                         |
| `variable.tf`              | Input variables                                      |
| `output.tf`                | Outputs                                              |
| `provider.tf`              | AWS and Helm providers                               |
| `version.tf`               | Terraform and provider version constraints           |
| `backend.tf`               | S3 remote state backend                              |
| `.tflint.hcl`              | TFLint config (terraform + AWS rulesets)             |
| `.pre-commit-config.yaml`  | Local pre-commit / pre-push hooks                    |
| `.github/workflows/ci.yml` | CI/CD pipeline                                       |

## Requirements

| Tool              | Version             |
| ----------------- | ------------------- |
| Terraform         | `>= 1.10` (CI uses `1.16.6`) |
| AWS provider      | `~> 6.21`           |
| Helm provider     | `~> 3.0`            |
| AWS CLI           | v2 (used for EKS token auth) |
| pre-commit, tflint, checkov, gitleaks | for local hooks |

You also need AWS credentials that can create VPC, IAM and EKS resources, and read/write the state bucket.

## Remote state

State is stored in S3 with native S3 locking (`use_lockfile = true`, needs Terraform >= 1.10) and encryption:

| Setting | Value                            |
| ------- | -------------------------------- |
| Bucket  | `<state-bucket-name>`            |
| Key     | `<path>/terraform.tfstate`       |
| Region  | `<region>`                       |

The bucket must exist before `terraform init`.

## Inputs

| Name                              | Type           | Sensitive | Description                                   |
| --------------------------------- | -------------- | :-------: | --------------------------------------------- |
| `project_name`                    | `string`       |           | Name prefix for all resources                 |
| `aws_region`                      | `string`       |           | AWS region                                    |
| `cidr_block`                      | `string`       |           | VPC CIDR                                      |
| `pub_subnet1_cidr_block`          | `string`       |           | Public subnet 1 CIDR                          |
| `pub_subnet2_cidr_block`          | `string`       |           | Public subnet 2 CIDR                          |
| `priv_subnet1_cidr_block`         | `string`       |           | Private subnet 1 CIDR                         |
| `priv_subnet2_cidr_block`         | `string`       |           | Private subnet 2 CIDR                         |
| `cluster_version`                 | `string`       |           | EKS Kubernetes version                        |
| `cluster_admin_arns`              | `list(string)` |           | IAM role/user ARNs given cluster admin access |
| `gitops_repo_url`                 | `string`       |           | SSH URL of the GitOps repo Argo CD syncs from |
| `gitops_ssh_private_key`          | `string`       | ✅        | Read-only deploy key for the GitOps repo      |
| `argocd_chart_version`            | `string`       |           | Argo CD Helm chart version                    |
| `argocd_apps_chart_version`       | `string`       |           | argocd-apps Helm chart version                |
| `namespace`                       | `string`       |           | Namespace for Argo CD                         |
| `kube_prometheus_stack_version`   | `string`       |           | kube-prometheus-stack Helm chart version      |
| `namespace_kube_prometheus_stack` | `string`       |           | Namespace for monitoring                      |
| `grafana_admin_password`          | `string`       | ✅        | Grafana admin password                        |
| `slack_webhook_url`               | `string`       | ✅        | Slack webhook for Grafana alerts              |

## Outputs

| Name               | Description              |
| ------------------ | ------------------------ |
| `cluster_name`     | Name of the EKS cluster  |
| `cluster_endpoint` | EKS cluster API endpoint |

## Local usage

1. Create `terraform.tfvars` (it is git-ignored — **never commit it**):

   ```hcl
   project_name            = "<project-name>"
   aws_region              = "<region>"
   cidr_block              = "<vpc-cidr>"
   pub_subnet1_cidr_block  = "<public-subnet-1-cidr>"
   pub_subnet2_cidr_block  = "<public-subnet-2-cidr>"
   priv_subnet1_cidr_block = "<private-subnet-1-cidr>"
   priv_subnet2_cidr_block = "<private-subnet-2-cidr>"
   cluster_version         = "<eks-version>"
   cluster_admin_arns      = ["arn:aws:iam::<account-id>:role/<role>"]

   gitops_repo_url           = "git@github.com:<org>/<gitops-repo>.git"
   argocd_chart_version      = "<version>"
   argocd_apps_chart_version = "<version>"
   namespace                 = "<argocd-namespace>"

   kube_prometheus_stack_version   = "<version>"
   namespace_kube_prometheus_stack = "<monitoring-namespace>"

   # Secrets — prefer TF_VAR_* environment variables over putting these in the file
   gitops_ssh_private_key = "<private-key>"
   grafana_admin_password = "<password>"
   slack_webhook_url      = "<webhook-url>"
   ```

   Sensitive values can be supplied as environment variables instead, e.g. `export TF_VAR_grafana_admin_password=...`.

2. Deploy:

   ```bash
   terraform init
   terraform fmt -check -recursive
   terraform validate
   terraform plan -out=tfplan
   terraform apply tfplan
   ```

3. Connect to the cluster:

   ```bash
   aws eks update-kubeconfig \
     --name "$(terraform output -raw cluster_name)" \
     --region <region>
   kubectl get nodes
   ```

   Your identity must be one of the `cluster_admin_arns`.

4. Tear down:

   ```bash
   terraform destroy
   ```

## Pre-commit hooks

```bash
pre-commit install          # installs pre-commit and pre-push hooks
pre-commit run --all-files  # run manually
```

Hooks run `terraform fmt`, `terraform validate`, `tflint` (using `.tflint.hcl`), `checkov` (skipping `CKV_TF_1`), and `gitleaks`.

## CI/CD

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on pushes to `main` and on pull requests:

1. **security-checks** — gitleaks scan of the full history and a Trivy filesystem scan (fails on HIGH/CRITICAL).
2. **deploy-infra** (after security-checks passes) — assumes an AWS role via OIDC, then runs `fmt -check`, `init`, `validate` and `plan`. **Pull requests stop at plan**; pushes to `main` also run `apply`.

Required GitHub settings:

| Kind     | Name             | Purpose                                         |
| -------- | ---------------- | ----------------------------------------------- |
| Variable | `REGION`         | AWS region for the credentials step             |
| Variable | `IAM_ROLE`       | ARN of the IAM role CI assumes via OIDC         |
| Secret   | `TFVARS`         | Full contents of `terraform.tfvars`             |
| Secret   | `GITOPS_SSH_KEY` | GitOps deploy key (exported as `TF_VAR_gitops_ssh_private_key`) |

## Notes

- `terraform.tfvars` holds secrets. It is listed in `.gitignore`; keep it that way and rotate any secret that has ever been committed or shared.
- Module versions are pinned with `?ref=<tag>`. Bump the ref in `main.tf` deliberately and review the plan.
