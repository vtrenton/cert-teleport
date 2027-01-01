# Registers this cluster with Argo CD on the hub. addons = "true" brings in the
# shared add-ons. Argo signs its own short-lived EKS tokens, so there are no
# credentials in here.
resource "kubernetes_secret_v1" "argocd_cluster" {
  count    = var.enabled ? 1 : 0
  provider = kubernetes.hub

  metadata {
    name      = "cluster-${local.cluster_name}"
    namespace = local.hub.argocd_namespace
    labels = merge(
      { "argocd.argoproj.io/secret-type" = "cluster" },
      var.argo_managed ? { addons = "true" } : {},
    )
  }

  data = {
    name   = local.cluster_name
    server = module.eks.cluster_endpoint
    config = jsonencode({
      awsAuthConfig   = { clusterName = local.cluster_name }
      tlsClientConfig = { insecure = false, caData = module.eks.cluster_certificate_authority_data }
    })
  }

  # Wait for the nodes, the access entries and the Pod Identity associations:
  # pods get credentials only if the association exists when they start.
  depends_on = [module.eks, aws_eks_pod_identity_association.this]
}

# What Argo deploys here: the Teleport chart with values/teleport.yaml, and
# deploy/ from this repo.
# Destroying this waits until Argo has pruned everything.
resource "kubernetes_manifest" "argocd_app" {
  count    = var.enabled && var.argo_managed ? 1 : 0
  provider = kubernetes.hub

  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name       = local.cluster_name
      namespace  = local.hub.argocd_namespace
      finalizers = ["resources-finalizer.argocd.argoproj.io"]
    }
    spec = {
      project = "default"
      sources = [
        {
          repoURL        = "https://charts.releases.teleport.dev"
          chart          = "teleport-cluster"
          targetRevision = "19.1.0"
          helm = {
            # Also the auth service account's name: see pod-identity.tf.
            releaseName = "teleport"
            valueFiles  = ["$values/values/teleport.yaml"]
          }
        },
        {
          repoURL        = "https://github.com/vtrenton/cert-teleport.git"
          targetRevision = "master"
          path           = "deploy"
          ref            = "values"
        },
      ]
      destination = {
        name      = local.cluster_name
        namespace = "teleport"
      }
      syncPolicy = {
        automated   = { prune = true, selfHeal = true }
        syncOptions = ["CreateNamespace=true", "ServerSideApply=true", "SkipDryRunOnMissingResource=true"]
        retry = {
          limit   = 10
          backoff = { duration = "15s", factor = 2, maxDuration = "5m" }
        }
      }
    }
  }

  timeouts {
    delete = "15m"
  }

  depends_on = [kubernetes_secret_v1.argocd_cluster]
}
