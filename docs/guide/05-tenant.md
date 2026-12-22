# Stage 5: The Tenant API

**Goal:** one small object creates a complete, isolated space for a team.

A **tenant** here is one namespace with walls around it. The team can deploy inside. It cannot see other teams, raise its own limits or change its network rules.

**At the end:** `team-a` and `team-b` are `READY`, and a script proves they cannot reach each other.

## 1. Publish the API

An API has two parts. The **XRD** (`xrd.yaml`) says what a team may write. The **Composition** (`composition.yaml`) says what gets built.

```bash
kubectl apply -f apis/tenant/xrd.yaml
```

```bash
kubectl wait xrd tenants.platform.ibtisam-iq.com --for=condition=Established --timeout=60s
```

The repository holds the finished platform, so its Composition already creates a kcp workspace. kcp arrives in Stage 9. For now, apply a copy without that last resource:

```bash
sed '/# 9\. The tenant/,/toFieldPath: status.workspaceURL/d' apis/tenant/composition.yaml > /tmp/tenant-composition.yaml
```

```bash
kubectl apply -f /tmp/tenant-composition.yaml
```

<details>
<summary>What does the Composition build?</summary>

| # | Object | Why |
|---|---|---|
| 1 | Namespace | The team's space |
| 2 | ResourceQuota | A limit on CPU, memory and pods |
| 3 | LimitRange | Default sizes, so that pods without them are not refused by the quota |
| 4 | NetworkPolicy | Only pods from the same namespace get in |
| 5 | NetworkPolicy | An exception for the database operator |
| 6 | RoleBinding | The team's group gets its rights |
| 7 | ServiceAccount | The identity that reads the team's passwords |
| 8 | SecretStore | The connection to the team's folder in OpenBao |
| 9 | kcp workspace | Added in Stage 9 |

</details>

## 2. Create two teams

```bash
kubectl apply -f examples/tenants.yaml
```

```bash
kubectl wait tenant team-a team-b --for=condition=Ready --timeout=120s
```

This can take a little over a minute. If the namespace is not there yet when Crossplane adds the other objects, the tenant shows `SYNCED False` and Crossplane tries again by itself.

## 3. Test the walls

```bash
./demo/isolation.sh
```

The script starts a web server in `team-b` and a debug pod in both teams, then tries what should be forbidden. The first run takes about a minute.

Expected: **7 lines with `PASS` and one with `FAIL`**. The failure is `can create postgres`, because that API does not exist until Stage 6. A warning about `postgres` has the same cause. The two `exit code 28` lines are blocked connections timing out, which is correct.

## 4. Break something and watch it return

```bash
./demo/drift.sh
```

```text
== Delete the tenant's default-deny NetworkPolicy
networkpolicy.networking.k8s.io "default-deny-cross-tenant" deleted from team-a namespace
restored after 1s
== Raise the pod quota by hand from 20 to 99
resourcequota/tenant-quota patched
reverted to 20 after 0s
```

Your seconds may differ. Crossplane created these objects one by one, so it notices each change and repairs it.

## Check

```bash
crossplane resource trace tenant/team-a
```

Expected: `Tenant/team-a` with `True True Available`, and eight objects below it. Most show `-`, because kinds such as Namespace have no ready status.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `READY False` and `"kcp" not found` | The full Composition was applied | Repeat the `sed` and `apply` commands of step 1 ([I-04](../troubleshooting.md#i-04-both-tenants-stuck-at-readyfalse-kcp-not-found)) |
| `cannot create resource` in `kubectl describe tenant team-a` | Crossplane has no rights yet | `kubectl apply -f platform/rbac/rbac.yaml` |
| `Unready resources: secret-store` | OpenBao has no rule for the team | `./platform/openbao/setup.sh team-a team-b` |

Real output of this stage: [evidence/terminal/stage-05.txt](../../evidence/terminal/stage-05.txt). At that time `team-a` was `small`, so its pod quota shows 10 and not 20.

**Next:** [Stage 6, the Postgres API](06-postgres.md)
