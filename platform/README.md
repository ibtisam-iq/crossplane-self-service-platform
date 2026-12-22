# platform

Everything the platform team installs. Teams never touch this folder.

| Folder | What it holds | Stage |
|---|---|---|
| [crossplane/](crossplane/) | Providers, functions and their access to the cluster | [3](../docs/guide/03-providers.md) |
| [operators/](operators/) | The other tools, as Helm releases that Crossplane installs | [3](../docs/guide/03-providers.md), [4](../docs/guide/04-openbao.md), [10](../docs/guide/10-gitops.md) |
| [openbao/](openbao/) | Scripts that create the rules and store passwords | [4](../docs/guide/04-openbao.md), [6](../docs/guide/06-postgres.md) |
| [rbac/](rbac/) | What Crossplane and the teams may do, and the network rule around OpenBao | [4](../docs/guide/04-openbao.md) |
| [kubevirt/](kubevirt/) | The KubeVirt install script | [8](../docs/guide/08-virtual-machine.md) |
| [kcp/](kcp/) | Scripts that start kcp and connect it to Crossplane | [9](../docs/guide/09-kcp.md) |
| [observability/](observability/) | What Prometheus reads, and the alerts | [11](../docs/guide/11-monitoring.md) |

- **Applied by:** `kubectl apply` or a script, by hand. Argo CD does not watch this folder ([D-21](../docs/decisions/02-architecture.md#d-21-argo-cd-watches-the-apis-and-the-requests-not-the-platform-folder)).
- **Safe to repeat:** every script can run again. `seed.sh` sets a new password each time, which starts a rotation.
