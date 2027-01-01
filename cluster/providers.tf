provider "aws" {
  region = var.region
}

# The HUB cluster, only to register this one with Argo CD. This stack never
# talks to its own cluster's API: everything inside it comes from Argo.
provider "kubernetes" {
  alias                  = "hub"
  host                   = local.hub.cluster_endpoint
  cluster_ca_certificate = base64decode(local.hub.cluster_certificate_authority_data)
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", local.hub.cluster_name, "--region", var.region]
  }
}
