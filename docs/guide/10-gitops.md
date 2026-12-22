# Stage 10: GitOps with Argo CD

**Goal:** a commit creates a database. Nobody runs `kubectl apply` for it.

[Argo CD](../concepts/argo-cd.md) watches your fork on GitHub and makes the cluster match it. Your fork must be public, because no credentials are set up here.

**At the end:** you create a file on GitHub, and `team-b` gets a database.

> [!NOTE]
> Run `free -m` first. This stage needs about 2 GiB. If less is `available`, close other programs on the VM.

## 1. Install Argo CD and Prometheus

Stage 11 uses Prometheus. Both arrive as Releases, like the operators before:

```bash
kubectl apply -f platform/operators/gitops-observability.yaml
```

```bash
kubectl -n platform-system wait release.helm.m.crossplane.io --all --for=condition=Ready --timeout=600s
```

Expected: six lines that end in `condition met`.

## 2. Store one more password

The repository also contains a second database for `team-a`, named `payments`. Argo CD will create it, so its password must exist first:

```bash
./platform/openbao/seed.sh team-a payments
```

## 3. Point Argo CD at your fork

Replace `<your-user>` with your GitHub name:

```bash
sed -i 's|github.com/ibtisam-iq/|github.com/<your-user>/|' gitops/applications.yaml
```

```bash
grep repoURL gitops/applications.yaml
```

Expected: two lines, both with your name. You do not have to commit this change, because Argo CD does not read the `gitops/` folder.

```bash
kubectl apply -f gitops/applications.yaml
```

<details>
<summary>Why are there two Applications?</summary>

They have different owners and different deletion rules ([D-20](../decisions/02-architecture.md#d-20-two-argo-cd-applications-with-different-deletion-rules)).

| Application | Folder | If a file is deleted from Git |
|---|---|---|
| `platform-apis` | `apis/` | The API is deleted, **and everything made from it, databases included** |
| `tenants` | `examples/` | Nothing is deleted, so a mistake cannot destroy a database |

</details>

Wait for both, then look:

```bash
kubectl -n argocd wait application platform-apis tenants --for=jsonpath='{.status.sync.status}'=Synced --timeout=600s
```

```bash
kubectl -n argocd wait application platform-apis tenants --for=jsonpath='{.status.health.status}'=Healthy --timeout=600s
```

```bash
kubectl -n argocd get applications
```

```text
NAME            SYNC STATUS   HEALTH STATUS
platform-apis   Synced        Healthy
tenants         Synced        Healthy
```

## 4. Order a database with a commit

You already stored a password for `team-b` in Stage 6. Now be `team-b`:

1. Open your fork on GitHub and choose **Add file**, then **Create new file**.
2. Name it `examples/team-b/orders-db.yaml`.
3. Paste this and commit to `main`:

```yaml
apiVersion: platform.ibtisam-iq.com/v1alpha1
kind: Postgres
metadata:
  name: orders
  namespace: team-b
spec:
  parameters:
    size: small
    storage: 1Gi
```

Argo CD checks GitHub every few minutes. To skip the wait:

```bash
kubectl -n argocd annotate application tenants argocd.argoproj.io/refresh=normal --overwrite
```

## Check

```bash
kubectl -n team-b get postgres --watch
```

Expected: `orders` appears and becomes `READY True` within a few minutes. Press `Ctrl+C` to stop watching.

The new file is on GitHub but not on your VM. `git pull` fetches it.

<details>
<summary>Optional: open the Argo CD page in a browser</summary>

The page shows each Application as a tree, from the request in Git down to the pods. The stage does not need it.

Print the password for the user `admin`:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
```

Open the port. The command keeps running, so use a second terminal for anything else:

```bash
kubectl -n argocd port-forward --address 0.0.0.0 svc/argocd-server 8080:443
```

Open port 8080 of the VM in a browser, with `https`. Argo CD uses its own certificate, so the browser may show a warning.

On iximiuz Labs, choose **Expose Port** on the playground page, enter port 8080 and set **HTTPS** to **Yes** ([how it works](https://labs.iximiuz.com/docs/playgrounds/expose-http-ports)). Keep the address private, because this login can change the cluster.

Log in and open `tenants` to see the tree. Press `Ctrl+C` in the terminal when you are done.

</details>

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `tenants` stays `Progressing` | Something in a team is not ready, often after a restart | `kubectl get tenants`, `kubectl get postgres -A`, then [After a restart](after-a-restart.md) |
| `authentication required` or `repository not found` | The fork is private or the name is wrong | Make the fork public and check `repoURL` |
| A change you made by hand disappears | Argo CD puts back what Git says | Change the file in Git |

Real output of this stage: [evidence/terminal/stage-10.txt](../../evidence/terminal/stage-10.txt). There, the `payments` database was the one ordered by a commit.

**Next:** [Stage 11, monitoring](11-monitoring.md)
