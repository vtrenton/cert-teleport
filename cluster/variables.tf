# The on/off switch, changed by PR like everything else. Switching off takes two:
# argo_managed = false, wait until Argo has pruned the cluster, then
# enabled = false. Teleport's data is in Postgres and S3, and stays.
variable "enabled" {
  type        = bool
  default     = true
  description = "Whether the cluster exists."
}

variable "argo_managed" {
  type        = bool
  default     = true
  description = "Whether Argo CD deploys the shared add-ons to this cluster."
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "kubernetes_version" {
  type    = string
  default = "1.37"
}

variable "node_instance_type" {
  type    = string
  default = "t4g.medium"
}

# One auth and one proxy instance per node.
variable "node_count" {
  type    = number
  default = 2
}
