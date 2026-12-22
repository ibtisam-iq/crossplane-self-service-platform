# KubeVirt

**In one sentence:** KubeVirt runs virtual machines as Kubernetes objects, next to containers.

## Why it exists

A container shares the kernel of its host. Some software cannot: it needs its own kernel, another operating system, or a full machine. Without KubeVirt, a company runs those VMs on a second platform with its own tools. With it, a VM is one more object that `kubectl`, network policies, quotas and GitOps already handle.

## How it works

```mermaid
flowchart LR
    X["VirtualMachine<br/><i>platform.ibtisam-iq.com<br/>what the team writes</i>"]
    VM["VirtualMachine<br/><i>kubevirt.io<br/>the lasting definition</i>"]
    VMI["VirtualMachineInstance<br/><i>the running VM</i>"]
    POD["virt-launcher pod<br/><i>libvirt and QEMU</i>"]
    G(["Guest OS<br/><i>CirrOS</i>"])
    SVC["Service<br/><i>SSH, port 22</i>"]

    X -- "Crossplane" --> VM
    X -- "Crossplane" --> SVC
    VM -- "virt-controller" --> VMI
    VMI -- "virt-controller" --> POD
    POD --> G
    SVC --> POD

    style X fill:#1f5fce,color:#fff,stroke:#1f5fce
    style G fill:#3fb27f,color:#fff,stroke:#3fb27f
```

- A **VirtualMachine** is the lasting definition, like a Deployment.
- A **VirtualMachineInstance** is the VM that runs now, like a Pod.
- **virt-launcher** is a normal pod. QEMU runs inside it and boots the guest.

Two objects here share the name `VirtualMachine`: the platform's own API and KubeVirt's. Use the full name with `kubectl` to choose the right one:

```bash
kubectl -n team-a get virtualmachines.platform.ibtisam-iq.com
```

## In this platform

- A team chooses a size, `v1.small` or `v1.medium`. It can also set the disk image and stop the VM. Any image is accepted. The [composition](../../apis/virtualmachine/composition.yaml) turns that into a KubeVirt VM and a Service.
- KubeVirt is installed by [install.sh](../../platform/kubevirt/install.sh).
- The memory limit is set on purpose. Without it, the VM's pod inherits the team's default of 512 MiB and never starts ([D-55](../decisions/05-implementation.md#d-55-the-vm-states-its-own-memory-limit)).

## Limits here

The lab has no `/dev/kvm`, so QEMU emulates the CPU in software. The API and the VM behave the same way, but slowly. With hardware virtualization, only the emulation setting changes ([D-26](../decisions/03-tools.md#d-26-kubevirt-under-software-emulation)).

## Read more

- [KubeVirt architecture](https://kubevirt.io/user-guide/architecture/)
- [Stage 8 of the guide](../guide/08-virtual-machine.md)
