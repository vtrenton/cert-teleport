# cert-teleport

Teleport Enterprise, on its own EKS cluster.

| Path | What | Applied by |
|---|---|---|
| `cluster/` | The `cert-teleport` EKS cluster and its registration with Argo CD on the hub | OpenTofu, in GitHub Actions |
| `deploy/` | Teleport and everything it needs inside the cluster | Argo CD |

## Making changes

Everything goes through a pull request to `master`. Nobody runs `tofu apply` by hand.

1. Push a branch and open a PR. The plan is posted as a comment.
2. Merge it. If `cluster/` changed, the apply waits for approval on the
   `production` environment.
3. Argo CD picks up changes in `deploy/` from `master` by itself, without that
   approval. Merging is the approval.
