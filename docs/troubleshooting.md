# Troubleshooting log

Eleven problems from building this platform, with cause and fix. They are listed in the order they happened. The terminal output of each stage is in [evidence/](../evidence/README.md).

| # | Stage | What you see | Status |
|---|---|---|---|
| [I-01](#i-01-kubectl-delete-without-a-name) | 3 | `no name was specified` | Solved |
| [I-02](#i-02-a-deleted-operator-deployment-never-came-back) | 3 | A deleted operator does not come back | Explained |
| [I-03](#i-03-helm-rollback-on-a-crossplane-managed-release-failed) | 3 | `conflict with "provider-helm"` | Solved |
| [I-04](#i-04-both-tenants-stuck-at-readyfalse-kcp-not-found) | 5 | Tenants stay `READY False`, `"kcp" not found` | Solved |
| [I-05](#i-05-openbao-returns-403-after-the-vm-restarted) | 6 | `403 ... preflight capability check` | Solved |
| [I-06](#i-06-stuck-inside-the-vm-console-kubectl-not-found-and-ctrlc-does-nothing) | 8 | `kubectl: not found`, `Ctrl+C` does nothing | Solved |
| [I-07](#i-07-the-guest-ignored-the-hostname-from-cloud-init) | 8 | The VM has another hostname than configured | Open, no impact |
| [I-08](#i-08-team-as-kcp-workspace-column-stays-empty-while-its-workspace-is-ready) | 9 | `KCP-WORKSPACE` is empty | Solved |
| [I-09](#i-09-argo-cd-stays-progressing-after-a-restart) | 10 | `tenants` stays `Progressing` | Solved |
| [I-10](#i-10-kcp-workspace-objects-synced-false-the-server-has-asked-for-the-client-to-provide-credentials) | 12 | `asked for the client to provide credentials` | Solved |
| [I-11](#i-11-rotatesh-rollout-timed-out-exceeded-quota-tenant-quota-argo-cd-tenants-degraded) | 12 | `exceeded quota: tenant-quota` | Solved |

[Fourteen more problems](#problems-from-the-first-test-build) were found and fixed in an earlier test build.

---

### I-01: `kubectl delete` without a name

**Symptom**

```text
$ kubectl delete deploy -n cnpg-system
error: resource(s) were provided, but no name was specified
```

**Cause:** `kubectl delete` needs a name, a label selector or `--all`. It does not guess.

**Fix:** name the object: `kubectl delete deploy cloudnative-pg -n cnpg-system`.

### I-02: A deleted operator Deployment never came back

**Symptom:** the CloudNativePG operator's Deployment was deleted by hand to test self-healing. It stayed deleted, while the Crossplane `Release` still showed `SYNCED True READY True`.

**Cause:** `provider-helm` compares the Helm release record: chart, version and values. It does not check whether the chart's objects still exist. Helm still said "deployed", so there was nothing to repair. The provider's source code confirms this.

**Fix:** none in the design. The operator was restored in I-03.

**Takeaway:** Crossplane repairs only what it watches. Objects that a Composition creates directly, such as a tenant's network policy, come back within a second. Objects inside a Helm chart do not.

### I-03: `helm rollback` on a Crossplane-managed release failed

**Symptom:** the attempt to repair I-02 with the Helm command line made it worse.

```text
$ helm -n cnpg-system rollback cloudnative-pg 1
Error: conflict occurred while applying object cnpg-system/cnpg-controller-manager-config ... conflict with "provider-helm": .data
```

The Deployment was back, but Helm had recorded revision 2 as `failed`.

**Cause:** two tools managed one release. Kubernetes records which tool owns each field, and refused the second one.

**Fix:** repair through the owner. Deleting the `Release` uninstalled the chart, and applying it again gave a clean revision 1:

```bash
kubectl -n platform-system delete release.helm.m.crossplane.io cloudnative-pg
```

```bash
kubectl apply -f platform/operators/cnpg-release.yaml
```

> [!CAUTION]
> This was safe only because no database existed yet. Uninstalling an operator can remove its CRDs, and with them every database. Once databases exist, change the `Release` to force an upgrade.

**Takeaway:** one owner per object ([D-14](decisions/02-architecture.md#d-14-one-owner-per-object-never-use-the-helm-cli-on-a-release)).

### I-04: Both Tenants stuck at `READY=False`, "kcp" not found

**Symptom**

```text
Tenant/team-a                                         True     False   Creating: Unready resources: kcp-workspace
├─ Object/kcp-workspace-team-a (platform-system)      False    -       ReconcileError: ...ClusterProviderConfig.kubernetes.m.crossplane.io "kcp" not found
```

**Cause:** the repository holds the finished Composition. Its ninth resource needs the kcp connection, which is created only in Stage 9. A request is ready only when all of its objects are.

**Fix:** apply the Composition without that resource until Stage 9. Both tenants were ready within 20 seconds. The [guide](guide/05-tenant.md#1-publish-the-api) now does this.

**Takeaway:** `SYNCED` means that the recipe was applied. `READY` means that every part works. `crossplane resource trace` shows which part is missing.

### I-05: OpenBao returns 403 after the VM restarted

**Symptom**

```text
URL: GET http://127.0.0.1:8200/v1/sys/internal/ui/mounts/tenants
Code: 403. Errors:
* preflight capability check returned 403, please ensure client's policies grant access to path "tenants/"
```

**Cause:** it looks like a permission problem, but the storage area was gone. OpenBao runs in dev mode and keeps everything in memory, so the restart emptied it. The token still worked, and `bao secrets list` no longer showed `tenants/`.

**Fix:** run [setup.sh](../platform/openbao/setup.sh) and [seed.sh](../platform/openbao/seed.sh) again. The full routine is in [After a restart](guide/after-a-restart.md).

### I-06: Stuck inside the VM console: `kubectl: not found`, and `Ctrl+C` does nothing

**Symptom**

```text
$ P=$(kubectl -n team-a get pod -l kubevirt.io=virt-launcher -o name)
-sh: kubectl: not found
$ ^C
$ logout
-sh: logout: not found
```

**Cause:** `virtctl console` sends every key to the VM, including `Ctrl+C`.

**Fix:** press `Ctrl+]` to return to your own terminal.

### I-07: The guest ignored the hostname from cloud-init

**Symptom:** cloud-init asked for the hostname `platform-vm`, but the guest called itself `jumpbox`, the name of the VM object.

**Cause:** not confirmed. CirrOS has its own small replacement for cloud-init, which may ignore the `hostname` key.

**Change made:** the fixed name was wrong anyway, because every VM would have asked for the same one. The Composition now uses the name of the request. The question about CirrOS stays open.

### I-08: team-a's `KCP-WORKSPACE` column stays empty while its workspace is Ready

**Symptom:** both workspaces existed, but only `team-b` showed its address in `kubectl get tenants`.

**Cause:** timing. `provider-kubernetes` reads the workspace right after creating it, when kcp still reports `Scheduling` and has no address. It looks again only at its next regular check, [every 10 minutes by default](https://github.com/crossplane-contrib/provider-kubernetes/blob/v1.5.0/cmd/provider/main.go#L95). `team-b` was probably read a moment later, when the address was already there.

**Fix:** none needed. The address appears by itself, after about 10 minutes. In a later build it took 11.

**Takeaway:** read the field itself before calling something broken: `kubectl get tenant team-a -o jsonpath='{.status.workspaceURL}'`.

### I-09: Argo CD stays `Progressing` after a restart

**Symptom:** the `tenants` Application was `Synced`, but stayed `Progressing` for many minutes. Both SecretStores showed `InvalidProviderConfig`.

**Cause:** the same as I-05. OpenBao was empty, so no tenant could log in, and nothing that needs a password became ready.

**Fix:** `setup.sh`, then `seed.sh`. Both Applications became `Healthy`.

### I-10: kcp workspace Objects `SYNCED False`: "the server has asked for the client to provide credentials"

**Symptom:** after a restart, Crossplane could no longer reach kcp. The tenants still showed `READY True`, because their workspaces already existed.

**Cause:** kcp writes new admin credentials when it starts. Crossplane still had the old ones.

**Fix:** run [connect-crossplane.sh](../platform/kcp/connect-crossplane.sh) after every start of kcp. It copies the current credentials.

### I-11: `rotate.sh` rollout timed out: `exceeded quota: tenant-quota`; Argo CD `tenants` Degraded

**Symptom:** the password changed, but the app's new pod was never created.

```text
exceeded quota: tenant-quota, requested: requests.memory=160Mi, used: requests.memory=2125336257, limited: requests.memory=2Gi
```

This message came from a separate check and is not in the saved terminal output, which shows the timeout and the full quota.

**Cause:** a rolling update needs room for one extra pod. A second database had used the last free memory of a `small` tenant.

**Impact:** no request failed, because the old pods kept running. They still held the old password, so a new database connection from them would have been refused.

**Fix:** `team-a` moved to `size: medium` with a [commit](../examples/tenants.yaml), and the rotation was run again: `0 of 90` requests failed. The stuck rollout did not continue by itself.

**Rejected:** a larger `small` size, which would change it for every team, and `maxSurge: 0`, which would leave only one pod running during each update.

---

## Problems from the first test build

These were found in an earlier test build, before the recorded run, so there is no terminal output for them here. The code already contains every fix.

| # | Stage | What happened | Cause | Fix |
|---|---|---|---|---|
| C-01 | 3 | No stable name to give a provider its rights | The ServiceAccount had a generated name | `DeploymentRuntimeConfig` with a fixed name |
| C-02 | 3 | `unknown field ... secretKeyRef.namespace` | A namespaced `Release` reads Secrets only from its own namespace | Keep the Secret in `platform-system` |
| C-03 | 5 | `cannot patch resource "resourcequotas"` | Crossplane v2 has no rights on built-in kinds by default | A ClusterRole that is aggregated into Crossplane's own |
| C-04 | 5 | Tenant stays not ready | Built-in kinds have no `Ready` condition | Explicit `readinessChecks` |
| C-05 | 5 | Pods refused: `must specify requests.cpu` | A quota without default sizes | A LimitRange in every tenant |
| C-06 | 6 | `Instance Status Extraction Error` | The tenant's network rules blocked the database operator | A rule that allows port 8000 from it |
| C-07 | 8 | `type bool is not supported for map transform` | `map` was used on a boolean | `convert` to a string first |
| C-08 | 8 | The VM's pod was refused: over the 512Mi limit | It inherited the tenant's default limit | An explicit memory limit on the VM |
| C-09 | 8 | SSH took many minutes | The guest searched for a metadata service that does not exist | A local cloud-init disk |
| C-10 | 8 | `virt-handler`: `too many open files` | Linux allows 128 inotify instances by default | A higher limit in Stage 1 |
| C-11 | 8 | `metadata.annotations: Too long` | KubeVirt's CRD is too large for a normal apply | `kubectl apply --server-side` |
| C-12 | 9 | `start-kcp.sh` never returned | kcp in the background held the terminal's input | `< /dev/null` |
| C-13 | 11 | Alert rules never loaded | The Prometheus chart loads only rules with its own label | `ruleSelectorNilUsesHelmValues: false` |
| C-14 | 12 | A VM rendered with `image: placeholder` and no error | `render` ignores defaults without the XRD | `--xrd` in every render |
