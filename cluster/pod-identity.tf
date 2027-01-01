# Service account → role. The first five are the same on every cluster.
locals {
  pod_identity = {
    lbc          = { ns = "kube-system", sa = "aws-load-balancer-controller", role = local.bs.pod_role_arns["cert-lbc"] }
    ebs-csi      = { ns = "kube-system", sa = "ebs-csi-controller-sa", role = local.bs.pod_role_arns["cert-ebs-csi"] }
    cert-manager = { ns = "cert-manager", sa = "cert-manager", role = local.bs.pod_role_arns["cert-dns"] }
    external-dns = { ns = "external-dns", sa = "external-dns", role = local.bs.pod_role_arns["cert-dns"] }
    eso          = { ns = "external-secrets", sa = "external-secrets", role = local.bs.pod_role_arns["cert-eso"] }
    # The chart names the auth service account after the Helm release ("teleport").
    # The proxy has its own, and gets no AWS access.
    recordings = { ns = "teleport", sa = "teleport", role = aws_iam_role.recordings.arn }
  }
}

resource "aws_eks_pod_identity_association" "this" {
  for_each        = var.enabled ? local.pod_identity : {}
  cluster_name    = module.eks.cluster_name
  namespace       = each.value.ns
  service_account = each.value.sa
  role_arn        = each.value.role
}
