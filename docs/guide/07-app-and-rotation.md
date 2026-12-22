# Stage 7: An app, and a password change without downtime

**Goal:** change the database password while an app uses it, without one failed request.

Three tools work together. External Secrets Operator updates the Secret. CloudNativePG changes the password inside PostgreSQL. Reloader replaces the app's pods one by one. The [README](../../README.md#how-a-password-changes-while-the-app-keeps-running) shows this as a diagram.

**At the end:** the new password works, the old one is refused, and 0 of 90 requests failed.

## 1. Deploy the app

```bash
kubectl apply -f examples/team-a/app.yaml
```

```bash
kubectl -n team-a rollout status deploy/inventory --timeout=300s
```

```bash
kubectl -n team-a exec deploy/debugbox -- curl -s http://inventory/health
```

Expected: `{"database":"reachable","status":"healthy"}`

<details>
<summary>Three details in <code>app.yaml</code> that make this work</summary>

- The annotation `secret.reloader.stakater.com/reload` names the Secret that Reloader watches.
- `maxUnavailable: 0` keeps the old pods until a new one is ready.
- The init container `wait-for-login` holds a new pod back until the new password works in the database.

</details>

## 2. Change the password

```bash
./demo/rotate.sh
```

The script sends one request per second to the app while the password changes. It needs about 90 seconds.

```text
wrote tenants/team-a/orders (new password, 20:23:14 UTC)
t+0s  Secret updated by ESO
t+1s  Reloader started a rollout
t+5s  rollout complete, all pods ready
new password login: 1
old password login: command terminated with exit code 2
probe: 90 requests, 0 failed
```

`1` is the answer to `select 1`, so the new password works. `exit code 2` means that the database refused the old one.

## Check

```bash
kubectl -n team-a get rs -l app=inventory
```

Expected: a new ReplicaSet with 2 pods, and the old one with 0.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| The rollout hangs in step 1 | The app waits for a working login | `kubectl -n team-a logs deploy/inventory -c wait-for-login --tail=5` |
| `timed out waiting for the condition` | Often the team has no memory left for the extra pod. `kubectl -n team-a get events` then shows `exceeded quota` | Use `size: medium` for the team ([I-11](../troubleshooting.md#i-11-rotatesh-rollout-timed-out-exceeded-quota-tenant-quota-argo-cd-tenants-degraded)) |
| `deployments.apps "debugbox" not found` | The debug pod comes from the isolation test | `./demo/isolation.sh` |

Real output of this stage: [evidence/terminal/stage-07.txt](../../evidence/terminal/stage-07.txt).

**Next:** [Stage 8, virtual machines](08-virtual-machine.md)
