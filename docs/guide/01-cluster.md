# Stage 1: The cluster

**Goal:** a one-node Kubernetes cluster that enforces network rules.

Every later stage runs on this cluster. Stage 5 separates teams with **NetworkPolicies**: rules that say which pods may talk to each other. They work only if the cluster's network software enforces them. This guide uses Calico for that.

**At the end:** one node named `platform-control-plane` with status `Ready`.

## 1. Raise the file-watch limits

Many programs in this project watch files, and Linux limits how many watchers one user can have. The default of 128 is too low: KubeVirt crashes in Stage 8 with `too many open files`.

Save the new limits in a file, so that they survive a restart:

```bash
printf 'fs.inotify.max_user_instances=1024\nfs.inotify.max_user_watches=1048576\n' | sudo tee /etc/sysctl.d/99-platform.conf
```

Load them:

```bash
sudo sysctl -p /etc/sysctl.d/99-platform.conf
```

Expected:

```text
fs.inotify.max_user_instances = 1024
fs.inotify.max_user_watches = 1048576
```

## 2. Install kind

[kind](https://kind.sigs.k8s.io/docs/user/quick-start/) runs a Kubernetes node as a Docker container.

```bash
curl -fsSLo /tmp/kind https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64
```

```bash
sudo install -m 0755 /tmp/kind /usr/local/bin/kind
```

## 3. Create the cluster

The cluster is described in [bootstrap/kind.yaml](../../bootstrap/kind.yaml). One line matters most: `disableDefaultCNI: true` turns off kind's own network, because Calico replaces it in the next step.

```bash
kind create cluster --config bootstrap/kind.yaml
```

```bash
kubectl get nodes
```

Expected: one node with status `NotReady`. That is correct, because the cluster has no network yet.

## 4. Install Calico

```bash
kubectl apply --server-side -f https://raw.githubusercontent.com/projectcalico/calico/v3.31.3/manifests/calico.yaml
```

Wait for the node. This can take a few minutes:

```bash
kubectl wait --for=condition=Ready node --all --timeout=300s
```

Expected: `node/platform-control-plane condition met`

## Check

```bash
kubectl get nodes
```

```text
NAME                     STATUS   ROLES           AGE   VERSION
platform-control-plane   Ready    control-plane   64s   v1.37.0
```

```bash
kubectl get pods -n kube-system
```

Expected: every pod is `Running`, including one `calico-node` and one `calico-kube-controllers`.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `permission denied` on the Docker socket | Your user is not in the `docker` group | `sudo usermod -aG docker $USER`, then log in again |
| `connection to the server localhost:8080 was refused` | The kubeconfig is missing, for example in a new session after a restart | `kind export kubeconfig --name platform` |
| The node stays `NotReady` | Calico is still starting or failed | `kubectl -n kube-system get pods`, then `kubectl -n kube-system describe pod` on the one that is not `Running` |

Real output of this stage: [evidence/terminal/stage-01.txt](../../evidence/terminal/stage-01.txt). Why kind and Calico: [D-24](../decisions/03-tools.md#d-24-kind-not-kubeadm) and [D-25](../decisions/03-tools.md#d-25-calico-instead-of-kinds-default-network).

**Next:** [Stage 2, Crossplane](02-crossplane.md)
