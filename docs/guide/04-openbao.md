# Stage 4: The password store

**Goal:** passwords live in OpenBao, and each team can read only its own.

This stage installs three tools. [OpenBao](../concepts/openbao.md) stores the passwords. [External Secrets Operator](../concepts/external-secrets.md) copies them into Kubernetes Secrets. [Reloader](../concepts/reloader.md) restarts an app when its Secret changes.

**At the end:** four Releases are `READY`, and OpenBao has one rule per team.

## 1. Create a random admin token

OpenBao's chart uses the word `root` as its default token. This script creates a random one and stores it in a Secret, never in Git:

```bash
./bootstrap/secrets.sh
```

Expected last line: `OpenBao dev token stored in secret platform-system/openbao-dev-values (key: token)`

## 2. Install the three tools

```bash
kubectl apply -f platform/operators/releases.yaml
```

```bash
kubectl -n platform-system wait release.helm.m.crossplane.io --all --for=condition=Ready --timeout=300s
```

Expected: four lines that end in `condition met`.

## 3. Check that the default token is refused

```bash
kubectl -n openbao exec openbao-0 -- env BAO_ADDR=http://127.0.0.1:8200 BAO_TOKEN=root bao token lookup
```

Expected: `Code: 403` and `permission denied`. An error is the right result here.

## 4. Create the rules for two teams

```bash
./platform/openbao/setup.sh team-a team-b
```

```text
Success! Enabled the kv-v2 secrets engine at: tenants/
Success! Enabled kubernetes auth method at: kubernetes/
configured tenant team-a
configured tenant team-b
```

<details>
<summary>What did the script configure?</summary>

- A storage area named `tenants/`, with one folder per team.
- Login with a Kubernetes identity. OpenBao asks the cluster whether a token is real, so no password is stored for this login.
- One **policy** per team: read only `tenants/<team>/`.
- One **role** per team: only the ServiceAccount `secrets-reader` in that team's namespace gets the policy.

</details>

## 5. Close the network around OpenBao

```bash
kubectl apply -f platform/rbac/rbac.yaml
```

The file holds a network policy that lets only External Secrets Operator reach OpenBao. It also holds two sets of permissions for Stage 5: what Crossplane may create, and what a team may do in its own namespace.

## Check

Define a shortcut that runs `bao` inside the OpenBao pod. It lasts until you close the terminal:

```bash
TOKEN=$(kubectl -n platform-system get secret openbao-dev-values -o jsonpath='{.data.token}' | base64 -d)
```

```bash
bao() { kubectl -n openbao exec -i openbao-0 -- env BAO_ADDR=http://127.0.0.1:8200 BAO_TOKEN="$TOKEN" bao "$@"; }
```

```bash
bao policy read tenant-team-a
```

```text
path "tenants/data/team-a/*" { capabilities = ["read"] }
path "tenants/metadata/team-a/*" { capabilities = ["read", "list"] }
```

```bash
kubectl -n openbao get networkpolicy
```

Expected: `allow-only-external-secrets`.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `namespaces "openbao" not found` in step 5 | The OpenBao Release is not ready | Wait for step 2 to finish, then apply again |
| `bao: command not found` | New terminal: the shortcut is gone | Run the two lines under **Check** again |
| `403 ... preflight capability check` | OpenBao restarted and lost its memory | [After a restart](after-a-restart.md) |

Real output of this stage: [evidence/terminal/stage-04.txt](../../evidence/terminal/stage-04.txt).

**Next:** [Stage 5, the Tenant API](05-tenant.md)
