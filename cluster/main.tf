data "aws_caller_identity" "current" {}

data "terraform_remote_state" "bootstrap" {
  backend = "s3"
  config = {
    bucket = "cert-tfstate-321051512565"
    key    = "cert-infra/bootstrap.tfstate"
    region = "us-east-1"
  }
}

data "terraform_remote_state" "hub" {
  backend = "s3"
  config = {
    bucket = "cert-tfstate-321051512565"
    key    = "cert-infra/cluster.tfstate"
    region = "us-east-1"
  }
}

# The hub's Argo CD role, which deploys into this cluster.
data "aws_iam_role" "argocd" {
  name = "cert-infra-argocd"
}

locals {
  bs           = data.terraform_remote_state.bootstrap.outputs
  hub          = data.terraform_remote_state.hub.outputs
  account_id   = data.aws_caller_identity.current.account_id
  cluster_name = "cert-teleport"
  cluster_arn  = "arn:aws:eks:${var.region}:${local.account_id}:cluster/${local.cluster_name}"
}
