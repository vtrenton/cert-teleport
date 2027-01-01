# Session recordings in S3, from the Teleport auth pods. The only role that
# belongs to this cluster alone.

data "aws_iam_policy_document" "pod_trust" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [local.cluster_arn]
    }
  }
}

resource "aws_iam_role" "recordings" {
  name                 = "cert-teleport-recordings"
  path                 = local.bs.workload_role_path
  permissions_boundary = local.bs.workload_boundary_arn
  assume_role_policy   = data.aws_iam_policy_document.pod_trust.json
}

# Teleport's documented policy for an existing bucket. No delete, and the
# bucket is versioned, so Teleport can't remove or silently replace a recording.
data "aws_iam_policy_document" "recordings" {
  statement {
    actions = [
      "s3:GetBucketVersioning",
      "s3:GetEncryptionConfiguration",
      "s3:ListBucket",
      "s3:ListBucketMultipartUploads",
      "s3:ListBucketVersions",
    ]
    resources = ["arn:aws:s3:::${local.bs.teleport_recordings_bucket}"]
  }
  statement {
    actions = [
      "s3:AbortMultipartUpload",
      "s3:GetObject",
      "s3:GetObjectRetention",
      "s3:GetObjectVersion",
      "s3:ListMultipartUploadParts",
      "s3:PutObject",
    ]
    resources = ["arn:aws:s3:::${local.bs.teleport_recordings_bucket}/*"]
  }
}

resource "aws_iam_role_policy" "recordings" {
  name   = "recordings"
  role   = aws_iam_role.recordings.id
  policy = data.aws_iam_policy_document.recordings.json
}
