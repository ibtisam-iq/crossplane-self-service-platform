# Stage 12: The final tests

**Goal:** prove that the whole platform works together, then clean up.

**At the end:** three scripts pass, and you know how to remove everything.

## 1. Look at the whole platform

```bash
kubectl get tenants
```

```bash
kubectl get postgres -A
```

```bash
kubectl -n argocd get applications
```

Expected: everything `READY True`, `Synced` and `Healthy`.

## 2. Run the three tests

```bash
./demo/isolation.sh
```

Expected: 8 lines with `PASS`.

```bash
./demo/drift.sh
```

Expected: `restored after ...` and `reverted to 20 after ...`

```bash
./demo/rotate.sh
```

Expected last line: `probe: 90 requests, 0 failed`

## 3. Test an API without a cluster

`render` shows what a Composition would build and changes nothing. It runs the functions in Docker. The [CI workflow](../../.github/workflows/render.yaml) does this on every push. In a fork, turn workflows on first, in the **Actions** tab:

```bash
crossplane composition render examples/team-a/vm.yaml apis/virtualmachine/composition.yaml platform/crossplane/functions.yaml --xrd=apis/virtualmachine/xrd.yaml --crossplane-version=v2.5.0 --timeout=5m
```

Expected: three YAML objects. First your request, then the KubeVirt `VirtualMachine` and the `Service` it would create.

> [!IMPORTANT]
> Always pass `--xrd`. Without it the defaults are missing, and the VM gets `image: placeholder` without any error.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `timed out waiting for the condition` in `rotate.sh` | Often no memory left in the team's quota | `kubectl -n team-a get events`, then [I-11](../troubleshooting.md#i-11-rotatesh-rollout-timed-out-exceeded-quota-tenant-quota-argo-cd-tenants-degraded) |
| Something was ready yesterday and is not today | The VM was restarted | [After a restart](after-a-restart.md) |
| `context deadline exceeded` in `render` | The first run downloads images | Run it again |

## Clean up

> [!CAUTION]
> This deletes the cluster, all databases and kcp's data. There is no undo.

```bash
pkill -x kcp
```

```bash
rm -rf ~/kcp-data
```

```bash
kind delete cluster --name platform
```

Your fork stays on GitHub. With it and this guide you can build the platform again.

Real output of this stage: [evidence/terminal/stage-12.txt](../../evidence/terminal/stage-12.txt).

**You are done.** To understand why the platform is built this way, read the [design decisions](../decisions/README.md).
