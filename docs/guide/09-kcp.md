# Stage 9: A kcp workspace for every team

**Goal:** each team gets its own API endpoint, separate from the cluster.

So far all teams share one Kubernetes API. [kcp](../concepts/kcp.md) is an API server without nodes or pods. It is divided into **workspaces**, and each one looks like its own empty cluster. Here it runs as one process on the VM, next to the cluster.

**At the end:** both teams have a workspace, and only `team-a`'s workspace offers the `Postgres` API.

> [!IMPORTANT]
> A `Postgres` created inside kcp is stored but not built. Carrying it to the cluster needs an extra component, api-syncagent, which this project leaves out ([D-06](../decisions/01-scope.md#d-06-kcp-without-api-syncagent)).

## 1. Start kcp

```bash
./platform/kcp/start-kcp.sh
```

Expected: `kcp is ready. Server: https://...:6443`

## 2. Connect Crossplane to kcp

```bash
./platform/kcp/connect-crossplane.sh
```

The script gives `provider-kubernetes` kcp's address and credentials as a second target named `kcp`.

## 3. Add the workspace to every team

Now apply the complete Composition, including the resource you left out in Stage 5:

```bash
kubectl apply -f apis/tenant/composition.yaml
```

You do not touch the tenants. Crossplane updates both of them:

```bash
sleep 60; kubectl get tenants
```

Expected: both `READY True`. The column `KCP-WORKSPACE` can stay empty for about 10 minutes, until the provider's next check. Then it shows an address that ends in `root:team-a` and `root:team-b`. You do not have to wait for it ([I-08](../troubleshooting.md#i-08-team-as-kcp-workspace-column-stays-empty-while-its-workspace-is-ready)).

## 4. Offer an API to one team

```bash
./platform/kcp/publish-api.sh team-a
```

The script publishes the `Postgres` API from a workspace named `producers` and connects `team-a` to it.

## Check

Save two values for the next commands. They last until you close the terminal:

```bash
export KCP=~/kcp-data/admin.kubeconfig
```

```bash
S=$(KUBECONFIG=$KCP kubectl config view -o jsonpath='{.clusters[?(@.name=="root")].cluster.server}')
```

`team-a` has the API:

```bash
KUBECONFIG=$KCP kubectl --server=$S:team-a api-resources --api-group=platform.ibtisam-iq.com
```

```text
NAME       SHORTNAMES   APIVERSION                         NAMESPACED   KIND
postgres                platform.ibtisam-iq.com/v1alpha1   true         Postgres
```

`team-b` does not:

```bash
KUBECONFIG=$KCP kubectl --server=$S:team-b api-resources --api-group=platform.ibtisam-iq.com
```

Expected: only the header line.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `kcp not ready after 180s` | kcp could not start | `tail ~/kcp-data/kcp.log` |
| A kcp command shows your cluster's nodes or namespaces | `$KCP` is empty in this terminal | Run the `export KCP=...` line again |
| `the server has asked for the client to provide credentials` | kcp restarted and has new credentials | `./platform/kcp/connect-crossplane.sh` ([I-10](../troubleshooting.md#i-10-kcp-workspace-objects-synced-false-the-server-has-asked-for-the-client-to-provide-credentials)) |

Real output of this stage: [evidence/terminal/stage-09.txt](../../evidence/terminal/stage-09.txt).

**Next:** [Stage 10, GitOps](10-gitops.md)
