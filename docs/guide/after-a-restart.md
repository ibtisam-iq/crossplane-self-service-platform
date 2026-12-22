# After a restart

Do this whenever the VM was stopped and started again. The cluster, the databases and Git are safe on disk. Three things are not: OpenBao keeps its data in memory, kcp is a plain process that stops, and kcp creates new credentials when it starts.

Do only the parts whose stage you have finished.

**1. Reach the cluster again.** Go back to the repository folder, and give the cluster two minutes to start:

```bash
cd ~/crossplane-self-service-platform
```

```bash
kind export kubeconfig --name platform
```

```bash
kubectl get nodes
```

**2. From Stage 4: set up OpenBao.** Continue when `openbao-0` shows `1/1` and `Running`:

```bash
kubectl -n openbao get pods
```

```bash
./platform/openbao/setup.sh team-a team-b
```

**3. From Stage 6: store new passwords,** one line for each password you stored before:

```bash
./platform/openbao/seed.sh team-a orders
```

```bash
./platform/openbao/seed.sh team-b orders
```

From Stage 10 also:

```bash
./platform/openbao/seed.sh team-a payments
```

**4. From Stage 9: start kcp and reconnect Crossplane.**

```bash
./platform/kcp/start-kcp.sh
```

```bash
./platform/kcp/connect-crossplane.sh
```

## Check

After a few minutes everything is ready again:

```bash
kubectl get tenants
```

```bash
kubectl get postgres -A
```

Expected: `READY True` on every line. If a tenant stays `False`, repeat step 2. If a database stays `False`, repeat step 3.

Production would not need this page: OpenBao would store its data on disk, and kcp would run as a managed service ([D-73](../decisions/06-process.md#d-73-a-restart-routine-instead-of-persistence)).
