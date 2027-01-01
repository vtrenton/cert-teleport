terraform {
  required_version = "~> 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.6"
    }
  }

  backend "s3" {
    bucket       = "cert-tfstate-321051512565"
    key          = "cert-teleport/cluster.tfstate"
    region       = "us-east-1"
    use_lockfile = true
  }
}
