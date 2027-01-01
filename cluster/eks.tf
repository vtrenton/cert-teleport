module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.30.2"

  create = var.enabled

  name               = local.cluster_name
  kubernetes_version = var.kubernetes_version

  vpc_id     = local.bs.vpc_id
  subnet_ids = local.bs.private_subnet_ids

  # Public endpoint for your laptop (IAM decides who gets in); private endpoint
  # for the nodes and for Argo CD on the hub.
  endpoint_public_access  = true
  endpoint_private_access = true

  security_group_additional_rules = {
    argocd = {
      description              = "Argo CD on the hub"
      type                     = "ingress"
      protocol                 = "tcp"
      from_port                = 443
      to_port                  = 443
      source_security_group_id = local.hub.node_security_group_id
    }
  }

  # Shared roles from bootstrap.
  create_iam_role = false
  iam_role_arn    = local.bs.eks_cluster_role_arn

  # Same frugal defaults as the hub.
  create_kms_key              = false
  encryption_config           = null
  enable_irsa                 = false
  enabled_log_types           = []
  create_cloudwatch_log_group = false

  authentication_mode                      = "API"
  enable_cluster_creator_admin_permissions = false

  addons = {
    vpc-cni = {
      addon_version  = "v1.23.4-eksbuild.3"
      before_compute = true
    }
    eks-pod-identity-agent = {
      addon_version  = "v1.5.0-eksbuild.3"
      before_compute = true
    }
    kube-proxy = {
      addon_version = "v1.37.0-eksbuild.49"
    }
    coredns = {
      addon_version = "v1.14.7-eksbuild.48"
    }
  }

  eks_managed_node_groups = {
    default = {
      ami_type        = "AL2023_ARM_64_STANDARD"
      instance_types  = [var.node_instance_type]
      min_size        = var.node_count
      max_size        = var.node_count
      desired_size    = var.node_count
      create_iam_role = false
      iam_role_arn    = local.bs.eks_node_role_arn

      # AMI updates replace nodes, so they don't ride along with unrelated applies.
      use_latest_ami_release_version = false
    }
  }

  access_entries = {
    # You (root for now, as on the hub).
    admin = {
      principal_arn = "arn:aws:iam::${local.account_id}:root"
      policy_associations = {
        admin = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
    argocd = {
      principal_arn = data.aws_iam_role.argocd.arn
      policy_associations = {
        admin = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
  }
}
