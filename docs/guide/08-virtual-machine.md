# Stage 8: The VirtualMachine API

**Goal:** a team orders a virtual machine the same way it ordered a database.

[KubeVirt](../concepts/kubevirt.md) runs the VMs. The lab has no hardware virtualization, so the CPU is emulated in software. It works, but slowly: give each step the time it asks for.

**At the end:** a VM named `jumpbox` is `Running`, and its SSH port answers.

## 1. Install KubeVirt

```bash
./platform/kubevirt/install.sh
```

This takes a few minutes. Run it as your normal user: it asks for `sudo` only to install the `virtctl` tool. Expected last line: `KUBEVIRT_READY`

## 2. Publish the API

```bash
kubectl apply -f apis/virtualmachine/xrd.yaml
```

```bash
kubectl wait xrd virtualmachines.platform.ibtisam-iq.com --for=condition=Established --timeout=60s
```

```bash
kubectl apply -f apis/virtualmachine/composition.yaml
```

## 3. Order a VM

```bash
kubectl apply -f examples/team-a/vm.yaml
```

```bash
kubectl -n team-a wait virtualmachines.platform.ibtisam-iq.com jumpbox --for=condition=Ready --timeout=300s
```

Use the full name `virtualmachines.platform.ibtisam-iq.com`. KubeVirt has a kind with the same short name.

## Check

```bash
kubectl -n team-a get virtualmachines.platform.ibtisam-iq.com
```

```text
NAME      STATE     IP              SYNCED   READY   RESPONSIVE   COMPOSITION               AGE
jumpbox   Running   10.96.235.205   True     True    True         virtualmachine-kubevirt   2m3s
```

The guest needs about another minute to boot. Then its SSH port answers:

```bash
kubectl -n team-a exec deploy/debugbox -- nc -zv -w 4 jumpbox-ssh 22
```

Expected: `succeeded!`

## Optional: log in

```bash
virtctl console jumpbox -n team-a
```

Press Enter once. The user is `cirros` and the password is `gocubsgo`.

> [!WARNING]
> You are now typing inside the VM. `Ctrl+C` does not bring you back. Press **`Ctrl+]`** to leave.

## If something goes wrong

| You see | Cause | Fix |
|---|---|---|
| `virt-handler` restarts with `too many open files` | The file-watch limit is too low | Step 1 of [Stage 1](01-cluster.md#1-raise-the-file-watch-limits) |
| `kubectl: not found` | You are still inside the VM | `Ctrl+]` ([I-06](../troubleshooting.md#i-06-stuck-inside-the-vm-console-kubectl-not-found-and-ctrlc-does-nothing)) |
| `Host is unreachable`, `Connection refused` or a timeout on port 22 | The guest is still booting | Wait a minute and try again |

Real output of this stage: [evidence/terminal/stage-08.txt](../../evidence/terminal/stage-08.txt).

**Next:** [Stage 9, kcp](09-kcp.md)
