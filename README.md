# cert-teleport

Teleport Enterprise, on its own EKS cluster.

| Path | What | Applied by |
|---|---|---|
| `cluster/` | The `cert-teleport` EKS cluster, its recordings role, and its registration with Argo CD on the hub | OpenTofu, in GitHub Actions |
| `values/teleport.yaml` | Settings for the Teleport chart. The chart version is in `cluster/argocd.tf` | Argo CD |
| `deploy/` | Secrets, the Keycloak connector, and the monthly restart | Argo CD |

Needs cert-cnpg (Postgres) and cert-keycloak (sign-in) running.

## Making changes

Everything goes through a pull request to `master`. Nobody runs `tofu apply` by hand.

1. Push a branch and open a PR. The plan is posted as a comment.
2. Merge it. If `cluster/` changed, the apply waits for approval on the
   `production` environment.
3. Argo CD picks up changes in `values/` and `deploy/` from `master` by itself,
   without that approval. Merging is the approval.

## Sign-in

```sh
tsh login --proxy=teleport.cert.trentonvanderwert.com
```

Or `https://teleport.cert.trentonvanderwert.com` in a browser. Both go through
Keycloak. Members of the group `teleport-admins` in realm `cert` get the roles
`access`, `editor` and `auditor`; nobody else from Keycloak gets in.

## Break-glass admin

One local admin, for when Keycloak is down. Create it once, after the first
install:

```sh
aws eks update-kubeconfig --name cert-teleport --region us-east-1
kubectl -n teleport exec deploy/teleport-auth -- \
  tctl users add <name> --roles=access,editor,auditor
```

Open the link it prints (valid for an hour), and set a strong password and MFA.
Keep both somewhere that doesn't depend on Keycloak. Pick a name that's hard to
guess and don't write it down in this public repo: the login page is public, and
repeated wrong passwords lock the account for a while.

```sh
tsh login --proxy=teleport.cert.trentonvanderwert.com --auth=local --user=<name>
```

The account is in Postgres, so it survives switching the cluster off and on.
It's not in `deploy/` on purpose: Argo would delete it at switch-off.

Lost the password or MFA? `tctl users reset <name>` in the auth pod prints a new
link. `tctl` there works without signing in at all, as long as Postgres is up.

## Where the data is

| What | Where |
|---|---|
| Cluster state (including Teleport's own CAs) and audit log | Postgres on cert-cnpg: `teleport_backend`, `teleport_audit` |
| Session recordings | `s3://cert-teleport-recordings-321051512565/records` |
| License, Postgres certificate, Keycloak client secret | Secrets Manager: `cert-teleport/*` |

Nothing is kept in this cluster, so it can be destroyed and rebuilt.

The auth pods restart on the 1st of each month to load renewed Postgres
certificates.

## Switch off

Two pull requests, changing the defaults in `cluster/variables.tf`:

1. `argo_managed = false`. Merge, approve, then wait until the only
   `cert-teleport-*` Applications left on the hub are the two `aws-*` ones.
   This should print nothing:
   ```sh
   aws resourcegroupstaggingapi get-resources --region us-east-1 \
     --resource-type-filters elasticloadbalancing:loadbalancer \
     --tag-filters Key=elbv2.k8s.aws/cluster,Values=cert-teleport \
     --query 'ResourceTagMappingList[].ResourceARN' --output text
   ```
2. `enabled = false`.

To switch back on, set both to `true` in one PR.
