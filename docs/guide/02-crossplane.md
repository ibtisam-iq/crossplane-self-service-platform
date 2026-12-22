# Stage 2: Crossplane

**Goal:** Crossplane runs in the cluster, and its command-line tool is on your VM.

Crossplane lets you add your own kinds to Kubernetes and decide what gets built when someone uses them. The rest of the platform is made with it. New to it? Read the [Crossplane page](../concepts/crossplane.md) first.

**At the end:** two Crossplane pods are `Running`, and `crossplane version` shows `v2.5.0` twice.

## 1. Install Crossplane

Helm installs software on Kubernetes from a package called a **chart**. One installed chart is a **release**.

```bash
helm repo add crossplane-stable https://charts.crossplane.io/stable
```

```bash
helm repo update
```

```bash
helm upgrade -i crossplane crossplane-stable/crossplane --version 2.5.0 -n crossplane-system --create-namespace --set metrics.enabled=true --wait --timeout 10m
```

`metrics.enabled=true` opens the metrics port that Prometheus reads in Stage 11.

## 2. Install the command-line tool

The install script leaves the program in the current folder, so run it in `/tmp`:

```bash
(cd /tmp && curl -fsSL https://raw.githubusercontent.com/crossplane/crossplane/main/install.sh | XP_VERSION=v2.5.0 sh)
```

```bash
sudo install -m 0755 /tmp/crossplane /usr/local/bin/crossplane
```

## Check

```bash
kubectl get pods -n crossplane-system
```

```text
NAME                                       READY   STATUS    RESTARTS   AGE
crossplane-7c5bdcf478-lpt8p                1/1     Running   0          13s
crossplane-rbac-manager-698d77b96b-7nksf   1/1     Running   0          13s
```

```bash
crossplane version
```

Expected: `v2.5.0` for the client and for the server.

```bash
kubectl api-resources --api-group=pkg.crossplane.io
```

Expected: a list that includes `Provider` and `Function`. Stage 3 uses both.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `helm` stops with a timeout | The images are still downloading | `kubectl -n crossplane-system get pods`, then run the same `helm` command again |
| A tutorial's `crossplane render` or `crossplane beta trace` is unknown | Older command names | Use `crossplane composition render` and `crossplane resource trace` |

Real output of this stage: [evidence/terminal/stage-02.txt](../../evidence/terminal/stage-02.txt).

**Next:** [Stage 3, providers](03-providers.md)
