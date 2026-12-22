# Stage 3: Providers and the first operator

**Goal:** Crossplane can install software, and it installs the database operator for you.

Crossplane does not know Helm by itself. A **provider** teaches it. This stage adds `provider-helm`, which installs Helm charts, and `provider-kubernetes`, which creates objects in any Kubernetes API. From here on, nothing on the platform is installed with the `helm` command.

An **operator** is a program that runs other software for you, here PostgreSQL. A `Release` is a Crossplane object that says: keep this Helm chart installed.

**At the end:** a `Release` named `cloudnative-pg` is `READY`, and you never ran `helm install` for it.

## 1. Install the providers and functions

```bash
kubectl apply -f platform/crossplane/packages.yaml
```

```bash
kubectl wait provider,function --all --for=condition=Healthy --timeout=300s
```

Expected: four lines that end in `condition met`.

<details>
<summary>What is in <code>packages.yaml</code>?</summary>

- Two **providers**, as described above.
- Two **functions**. `function-patch-and-transform` fills in templates, and `function-auto-ready` decides when a request is ready. The three platform APIs use both.
- Two **DeploymentRuntimeConfigs**. They give each provider a ServiceAccount with a fixed name. Without them the name gets a random suffix, and the next step could not grant rights to it.

</details>

## 2. Give the providers access to the cluster

```bash
kubectl apply -f platform/crossplane/provider-configs.yaml
```

> [!CAUTION]
> This file makes both providers `cluster-admin`. That is a lab shortcut. A shared platform gives each provider only the kinds it manages ([D-46](../decisions/04-security.md#d-46-providers-run-as-cluster-admin)).

## 3. Let Crossplane install CloudNativePG

[CloudNativePG](../concepts/cloudnativepg.md) runs PostgreSQL on Kubernetes. The `Postgres` API needs it in Stage 6.

```bash
kubectl apply -f platform/operators/cnpg-release.yaml
```

```bash
kubectl -n platform-system wait release.helm.m.crossplane.io cloudnative-pg --for=condition=Ready --timeout=300s
```

## Check

```bash
kubectl get release.helm.m.crossplane.io -n platform-system
```

```text
NAME             CHART            VERSION   SYNCED   READY   STATE      REVISION   DESCRIPTION        AGE
cloudnative-pg   cloudnative-pg   0.30.0    True     True    deployed   1          Install complete   51s
```

`SYNCED` means that the last attempt to apply it worked. `READY` means that you can use it.

```bash
helm list -A
```

Expected: `cloudnative-pg` is in the list, although you never installed it by hand.

## Good to know

A `Release` watches the Helm release, not each object inside it. If someone deletes the operator's Deployment by hand, `READY` stays `True` and the Deployment does not come back ([I-02](../troubleshooting.md#i-02-a-deleted-operator-deployment-never-came-back)). Objects that Crossplane creates directly do come back. You will see that in Stage 5.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `no matches for kind "ClusterProviderConfig"` | The providers are not ready yet | Wait until `kubectl get providers` shows `HEALTHY True`, then apply again |
| `conflict with "provider-helm"` after a `helm` command | Two owners for one release | Never use `helm upgrade` or `helm rollback` on these charts; change the `Release` file ([I-03](../troubleshooting.md#i-03-helm-rollback-on-a-crossplane-managed-release-failed)) |

Real output of this stage: [evidence/terminal/stage-03.txt](../../evidence/terminal/stage-03.txt).

**Next:** [Stage 4, OpenBao](04-openbao.md)
